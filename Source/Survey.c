// SPDX-License-Identifier: GPL-3.0-only
#include "Survey.h"
#include <mach/mach.h>
#include <math.h>
#include <string.h>
#include <stdlib.h>

// Cache the sensor inventory for one awake session, never a live reading.
enum { maxTemps=192, maxFans=16 };
typedef struct {uint32_t key; KeyInfo info;} Sensor;
typedef struct {Sensor data[maxTemps]; int count;} Group;
typedef struct {int index; Sensor rpm; float lo,hi;} Source;
struct Survey {
    Device dev;
    Group cpu,gpu;
    Sensor watts;
    Source fans[maxFans];
    int count; // -1 unknown. A confirmed zero has different UI semantics.
};

static Sensor find(Device d,uint32_t key){
    KeyInfo info;
    if(!describe(d,key,&info))return (Sensor){0};
    bool valid=(info.size==4 && (info.type==KEY("flt ") || info.type==KEY("ui32"))) ||
        (info.size==2 && (info.type==KEY("sp78") || info.type==KEY("fpe2") || info.type==KEY("ui16"))) ||
        (info.size==1 && info.type==KEY("ui8 "));
    if(!valid)return (Sensor){0};
    return (Sensor){key,info};
}
static float number(Device d,Sensor sensor){
    Request r;
    if(!sensor.key || !fetch(d,sensor.key,sensor.info,&r))return NAN;
    const uint8_t *p=r.payload;
    switch(sensor.info.type){
        case FOUR('f','l','t',' '): {float f;memcpy(&f,p,4);return isfinite(f)?f:NAN;}
        case FOUR('s','p','7','8'):return (int16_t)(p[0]*256+p[1])/256.f;
        case FOUR('f','p','e','2'):return (p[0]*256+p[1])/4.f;
        case FOUR('u','i','8',' '):return p[0];
        case FOUR('u','i','1','6'):return p[0]*256+p[1];
        case FOUR('u','i','3','2'):return (float)KEY(p);
    }
    return NAN;
}
static float bounded(float v,float min,float max){return v>=min && v<=max?v:NAN;}
static void add(Device d,Group *g,uint32_t key){
    if(g->count>=maxTemps)return;
    Sensor s=find(d,key);
    if(s.info.type!=KEY("flt ") && s.info.type!=KEY("sp78"))return;
    for(int i=0;i<g->count;i++)if(g->data[i].key==key)return;
    g->data[g->count++]=s;
}
static void temperatures(Survey *s,bool silicon){
    Device d=s->dev;
    float count=number(d,find(d,KEY("#KEY")));
    if(count>0 && count<=16384 && floorf(count)==count){
        for(unsigned i=0;i<(unsigned)count;i++){
            Request r;
            if(!query(d,(Request){.operation=8,.index=i},&r))continue;
            uint32_t k=r.key;
            if(k>>24!='T')continue;
            unsigned b=k>>16&255,c=k>>8&255,e=k&255;
            if(silicon){
                if(c<'0'||c>'9')continue;
                if(b=='p'||b=='e'||b=='m')add(d,&s->cpu,k);
                else if(b=='g')add(d,&s->gpu,k);
            }else{
                if(k==KEY("TCGC")||k==KEY("TGDD")||(b=='G' && c>='0' && c<='9' && e=='D'))add(d,&s->gpu,k);
                else if(k==KEY("TCAD")||k==KEY("TCXC")||k==KEY("TCXc")||
                        (b=='C' && ((c>='0'&&c<='9')||(c>='A'&&c<='F')) && (e=='C'||e=='D'||e=='c'||e=='d')))add(d,&s->cpu,k);
            }
        }
    }
    // Secondary per-die layout. Use only as a fallback, never count the
    // letter-indexed TfC* channels as processor cores.
    if(silicon){
        bool hasPerformance=false;
        for(int i=0;i<s->cpu.count;i++)if((s->cpu.data[i].key>>16&255)=='p')hasPerformance=true;
        if(!hasPerformance){
            const char *alt="Tf04Tf09Tf0ATf0BTf0DTf0ETf44Tf49Tf4ATf4BTf4DTf4E";
            for(;*alt;alt+=4)add(d,&s->cpu,KEY(alt));
        }
        if(!s->gpu.count){
            const char *alt="Tf14Tf18Tf19Tf1ATf24Tf28Tf29Tf2A";
            for(;*alt;alt+=4)add(d,&s->gpu,KEY(alt));
        }
    }
    // Some SMC implementations allow direct queries but omit the index.
    const char *cpu=silicon?"Tp01Tp05Tp09Tp0DTp0HTp0LTp0PTp0TTp0XTp0bTp0fTp0jTp1hTp1tTp1pTp1lTp04Tp0CTp0KTp0aTe05Te09Te0HTe0STp00Tm00":"TC0DTCADTCXCTCXcTC0CTC1CTC2CTC3CTC4C";
    const char *gpu=silicon?"Tg05Tg0DTg0LTg0TTg0fTg0jTg04Tg0CTg0KTg0GTg0HTg1UTg1kTg0dTg0eTg0kTg08":"TG0DTG1DTGDDTCGC";
    if(!s->cpu.count)for(;*cpu;cpu+=4)add(d,&s->cpu,KEY(cpu));
    if(!s->gpu.count)for(;*gpu;gpu+=4)add(d,&s->gpu,KEY(gpu));
    if(!silicon && !s->cpu.count)add(d,&s->cpu,KEY("TC0P"));
    if(!silicon && !s->gpu.count)add(d,&s->gpu,KEY("TG0P"));
}
static void tachometers(Survey *s){
    Device d=s->dev;
    Sensor num=find(d,KEY("FNum"));
    float n=number(d,num);
    bool known=n>=0 && n<=maxFans && floorf(n)==n &&
        (num.info.type==KEY("ui8 ")||num.info.type==KEY("ui16")||num.info.type==KEY("ui32"));
    int total=known?(int)n:maxFans;
    s->count=0;
    for(int i=0;i<total;i++){
        unsigned c="0123456789ABCDEF"[i];
        Sensor ac=find(d,FOUR('F',c,'A','c'));
        if(!known && !ac.key)continue;
        float lo=bounded(number(d,find(d,FOUR('F',c,'M','n'))),0,30000);
        float hi=bounded(number(d,find(d,FOUR('F',c,'M','x'))),1,30000);
        if(lo>=hi){lo=NAN;hi=NAN;}
        s->fans[s->count++]=(Source){i,ac,lo,hi};
    }
    if(!known && !s->count)s->count=-1;
}
Survey *surveyOpen(bool silicon){
    Survey *s=calloc(1,sizeof(*s));
    if(!s)return NULL;
    if(!smc_open(&s->dev)){free(s);return NULL;}
    temperatures(s,silicon);
    tachometers(s);
    if(silicon)s->watts=find(s->dev,KEY("PHPC"));
    return s;
}
void surveyClose(Survey *s){
    if(s){smc_close(&s->dev);free(s);}
}
static float peak(Device d,Group *g){
    float high=NAN;
    for(int i=0;i<g->count;i++)high=fmaxf(high,bounded(number(d,g->data[i]),5,130));
    return high;
}
Measurements surveyRead(Survey *s,Tachometer *fans,int capacity){
    Measurements m={NAN,NAN,NAN,-1};
    if(!s)return m;
    m.cpu=peak(s->dev,&s->cpu);
    m.gpu=peak(s->dev,&s->gpu);
    m.watts=bounded(number(s->dev,s->watts),0,1000);
    if(!fans || capacity<s->count)return m;
    m.fans=s->count;
    for(int i=0;i<s->count;i++){
        Source f=s->fans[i];
        fans[i]=(Tachometer){f.index,bounded(number(s->dev,f.rpm),0,30000),f.lo,f.hi};
    }
    return m;
}
float systemLoad(uint32_t previous[4]){
    _Static_assert(CPU_STATE_MAX==4,"CPU state buffer length");
    host_cpu_load_info_data_t load;
    mach_msg_type_number_t n=HOST_CPU_LOAD_INFO_COUNT;
    host_t host=mach_host_self();
    kern_return_t rc=host_statistics(host,HOST_CPU_LOAD_INFO,(host_info_t)&load,&n);
    mach_port_deallocate(mach_task_self(),host);
    if(rc!=KERN_SUCCESS || n!=HOST_CPU_LOAD_INFO_COUNT)return NAN;
    bool first=true;
    double total=0,idle=0;
    for(int i=0;i<CPU_STATE_MAX;i++){
        if(previous[i])first=false;
        uint32_t diff=load.cpu_ticks[i]-previous[i];
        previous[i]=load.cpu_ticks[i];
        total+=diff;
        if(i==CPU_STATE_IDLE)idle=diff;
    }
    return first || total<=0?NAN:(float)(100*(total-idle)/total);
}

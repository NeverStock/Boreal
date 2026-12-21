// SPDX-License-Identifier: GPL-3.0-only
#include "Board.h"
#include <stdio.h>
#include <unistd.h>
int main(void) {
    Device d={0};
    if(!compatible() || !smc_open(&d)) return 1;
    for(int i=0;i<6;i++) {
        Snapshot s;
        int ok=sample(d,&s);
        printf("ok=%d CPU=%.1f (%d) GPU=%.1f (%d) PHPC=%.2f W L/R %.0f/%.0f, max %.0f/%.0f, modes %d/%d, lid=%d\n",
               ok,s.cpu,s.cpuCount,s.gpu,s.gpuCount,s.socWatts,s.left.rpm,s.right.rpm,
               s.left.max,s.right.max,s.left.mode,s.right.mode,clamshellClosed());
        if(!ok) return 2;
        usleep(500000);
    }
    smc_close(&d);
    return 0;
}

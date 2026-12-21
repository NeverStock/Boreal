// SPDX-License-Identifier: GPL-3.0-only
import Foundation
import Combine

// The direct system limits and the experimental CPU estimate stay separate.
// One instance per visible session. All methods run on the diagnostics queue.
enum CPUStatus: String,Equatable,Codable {
    case idle, sampling, clear, signal, slowdown, likely, unavailable
    func text(_ tr: Strings) -> String {
        switch self {
        case .idle: return tr.cpuDiagnostic.idle
        case .sampling: return tr.cpuDiagnostic.sampling
        case .signal: return tr.cpuDiagnostic.signal
        case .slowdown: return tr.cpuDiagnostic.slowdown
        case .likely: return tr.cpuDiagnostic.likely
        case .clear: return tr.throttle.clear
        case .unavailable: return tr.noData
        }
    }
}

struct CPUEvidence {
    // Carry only an ordinal reference across a momentary window occlusion.
    // Never carry output, trigger counters or consecutive intervals.
    struct Reference {
        fileprivate let measured:Double
        fileprivate let levels:[Double?]
    }
    struct Continuity {
        var latest:Reference?
        private var hidden:Double?
        mutating func hide(at time:Double,temporary:Bool) {
            if !temporary {latest=nil}
            hidden=temporary ? time:nil
        }
        mutating func take(at time:Double)->Reference? {
            defer {self=Self()}
            guard let hidden, (0...3).contains(time-hidden) else {return nil}
            return latest
        }
    }
    private struct History {
        var baseline:Double?
        var previous:Double?
        var triggers=0
        var drops=0
        var pressureDrops=0
        var hotDrops=0

        // The reference and every consecutive interval belong to this cluster.
        // Rank differences are ordinal and cannot measure a percentage loss.
        mutating func observe(_ g:CPUCluster, temperature:Float?, thermal:ProcessInfo.ThermalState) {
            let stable = thermal == .nominal && g.signal < 0.01
            if stable, let previous, abs(previous-g.level)<0.05 {
                baseline=max(baseline ?? 0,min(previous,g.level))
            }
            previous=stable ? g.level:nil
            guard let baseline else {return}
            let drop=baseline-g.level
            let temp=temperature.flatMap { $0.isFinite ? $0:nil } ?? 0
            let pressure=thermal == .fair || thermal == .serious || thermal == .critical
            // Relax the exit thresholds only after actually entering the state.
            drops=drop >= (drops == 2 ? 0.08:0.12) ? min(2,drops+1):0
            pressureDrops=pressure && temp>=75 && drop>=0.12 ? min(2,pressureDrops+1):0
            // Without a system warning wait for a deeper, longer drop while hot.
            let sustained=hotDrops == 5
            let hot=temp >= (sustained ? 90:95) && drop >= (sustained ? 0.15:0.20)
            hotDrops=hot ? min(5,hotDrops+1):0
        }
    }
    private var history=Array(repeating:History(),count:3)
    private var last:Double?
    private(set) var status:CPUStatus = .idle
    private(set) var reference:Reference?
    private var rechecking=false

    // Return nil for a failed sample, [] for a new baseline.
    mutating func update(time:Double, load:Float, temperature:Float?,
                         thermal:ProcessInfo.ThermalState, lowPower:Bool,
                         resume:Reference?=nil,read:(Bool)->[CPUCluster]?) -> CPUStatus {
        let hot=(temperature ?? 0) >= 75 || thermal != .nominal
        let threshold:Float = last == nil ? 30 : 20
        guard load.isFinite, (0...100).contains(load), load >= threshold else {
            if last != nil {self=Self()}
            status=(0...100).contains(load) ? .idle : .unavailable
            return status
        }
        if let last {
            let dt=time-last
            if dt<0 || dt>8 {self=Self()}
            else if dt < (hot ? 2.0:4.0) {
                // Even a short break between reads invalidates the comparison.
                // Do not wake IOReport early or discard independent trigger data.
                if load<75 || lowPower {
                    for i in history.indices {
                        history[i]=History(triggers:history[i].triggers)
                    }
                    reference=nil
                    rechecking=false
                    if status == .slowdown || status == .likely {status = .clear}
                }
                return status
            }
        }
        let fresh=last == nil
        last=time
        reference=nil
        guard let groups=read(fresh) else {
            history=Array(repeating:History(),count:3)
            rechecking=false
            status = .unavailable
            return status
        }
        guard !fresh, groups.count==3 else {
            history=Array(repeating:History(),count:3)
            rechecking=false
            // A first visible sensor cycle can take six seconds. Require a
            // recent reference and ongoing high load and heat on return.
            if fresh, groups.isEmpty, let resume, (0...10).contains(time-resume.measured),
               load>=75, !lowPower, let temperature, temperature.isFinite, temperature>=90 {
                for i in history.indices {history[i].baseline=resume.levels[i]}
                rechecking=true
            }
            status = .sampling
            return status
        }
        var event=false, slower=false, probable=false
        for (i,g) in groups.enumerated() {
            // One busy cluster must show the same evidence twice in a row.
            // An event alone does not tell us whether heat caused it.
            var h=history[i]
            let triggers = g.activity>=0.5 && g.signal>=0.01 ? min(2,h.triggers+1):0
            event = event || triggers==2
            if g.activity>=0.85 && load>=75 && !lowPower {
                h.observe(g,temperature:temperature,thermal:thermal)
                slower = slower || h.drops==2
                probable = probable || h.pressureDrops==2 || h.hotDrops==5
            } else {
                h=History()
            }
            h.triggers=triggers
            history[i]=h
        }
        if probable {
            reference=Reference(measured:time,levels:history.map {
                $0.pressureDrops==2 || $0.hotDrops==5 ? $0.baseline:nil
            })
        }
        let pending=rechecking && history.contains{$0.drops==1}
        rechecking=false
        status=probable ? .likely : slower ? .slowdown : event ? .signal : pending ? .sampling:.clear
        return status
    }
}


struct Throttling: Equatable {
    enum State { case unavailable, sampling, clear, slowdown, likely, cpuLimit, gpuLimit, thermal }
    var thermal: ProcessInfo.ThermalState?
    var speed: Int?
    var scheduler: Int?
    var gpu: Bool?
    var diagnostic:CPUStatus?

    // Only macOS can confirm a CPU ceiling. Trigger counters alone stay
    // in details because they establish neither a slowdown nor its cause.
    var cpuState: State {
        if (speed ?? 100)<100 || (scheduler ?? 100)<100 {return .cpuLimit}
        if diagnostic == .likely {return .likely}
        if diagnostic == .slowdown {return .slowdown}
        if diagnostic == .sampling {return .sampling}
        if diagnostic == .clear || diagnostic == .signal || speed != nil || scheduler != nil {
            return .clear
        }
        return .unavailable
    }
    var state: State {
        if thermal == .serious || thermal == .critical {return .thermal}
        if gpu == true {return .gpuLimit}
        if cpuState != .unavailable {return cpuState}
        return thermal == .nominal || thermal == .fair || gpu != nil ? .clear:.unavailable
    }
    mutating func apply(_ limits:PowerLimits) {
        speed=(0...100).contains(limits.speed) ? Int(limits.speed) : nil
        scheduler=(0...100).contains(limits.scheduler) ? Int(limits.scheduler) : nil
        gpu=limits.gpu == 1 ? true : limits.gpu == 0 ? false : nil
    }
    func title(_ tr:Strings)->String {
        switch state {
        case .unavailable: return tr.noData
        case .clear: return tr.throttle.clear
        case .cpuLimit: return tr.throttle.cpu
        case .sampling: return tr.cpuDiagnostic.sampling
        case .slowdown: return tr.cpuDiagnostic.slowdown
        case .likely: return tr.cpuDiagnostic.likely
        case .gpuLimit: return tr.throttle.active+" (GPU)"
        case .thermal: return tr.throttle.active
        }
    }
}

// Sampling runs independently of the fan queue. There is no extra timer.
// Each visible session owns its subscription and late results cannot cross
// a hide, session switch or sleep boundary.
#if BOREAL_PANEL
final class ThrottleMonitor {
    var reading=Throttling()
}
#else
final class ThrottleMonitor: ObservableObject {
    var changed:(()->Void)?
    @Published private(set) var reading=Throttling() {
        didSet {if reading != oldValue {changed?()}}
    }
    struct Input {
        let temperature:Float?
        let load:Float?
        let invalid:Bool
    }
    private final class Session {
        // A queued task can outlive the view. Never open a new subscription
        // for an invalidated session, and discard any read already in flight.
        private let lock=NSLock()
        private var cancelled=false
        func cancel(){lock.withLock{cancelled=true}}
        var active:Bool {lock.withLock{!cancelled}}
        var reference:CPUEvidence.Reference? // diagnostics queue after creation
        #if !BOREAL_TESTS
        private static let supported=cpuTraceSupported()
        private var ticks=[UInt32](repeating:0,count:4)
        private var trace:OpaquePointer?
        private var retryAfter=0.0
        private var evidence=CPUEvidence()
        private func sampleCPU(_ reset:Bool,at time:Double)->[CPUCluster]? {
            guard active, time>=retryAfter else {return nil}
            if trace==nil {trace=cpuTraceOpen()}
            guard active else {return nil}
            var clusters=[CPUCluster](repeating:CPUCluster(),count:3)
            let result=cpuTraceRead(trace,&clusters,reset)
            if result<0 {
                cpuTraceClose(trace);trace=nil;retryAfter=time+60
                return nil
            }
            return result==1 ? clusters:[]
        }
        #endif
        func cpu(_ input:Input?) -> CPUStatus? {
            #if BOREAL_TESTS
            return nil
            #else
            guard Self.supported, active, let input else {return nil}
            if input.invalid {
                evidence=CPUEvidence()
                reference=nil
                ticks=[UInt32](repeating:0,count:4)
                return .unavailable
            }
            let first=input.load==nil && !ticks.contains(where:{$0 != 0})
            let load=input.load ?? systemLoad(&ticks)
            if first && !load.isFinite && ticks.contains(where:{$0 != 0}) {return .sampling}
            let process=ProcessInfo.processInfo
            let now=process.systemUptime
            let result=evidence.update(time:now,load:load,temperature:input.temperature,
                                   thermal:process.thermalState,lowPower:process.isLowPowerModeEnabled,resume:reference) {
                self.sampleCPU($0,at:now)
            }
            reference=evidence.reference
            return result
            #endif
        }

        var busy=false // main queue only
        var handle: OpaquePointer? // worker queue only
        var opened=false
        func read()->PowerLimits {
            #if BOREAL_TESTS
            return PowerLimits(speed:-1,scheduler:-1,gpu:-1)
            #else
            if !opened {handle=limitsOpen();opened=true}
            return limitsRead(handle)
            #endif
        }
        func close() {
            #if !BOREAL_TESTS
            cpuTraceClose(trace);trace=nil
            limitsClose(handle)
            #endif
            handle=nil
        }
    }
    private let queue=DispatchQueue(label:"local.boreal.thermal",qos:.utility)
    private var session:Session?
    private var continuity=CPUEvidence.Continuity() // main queue only
    private var observer:NSObjectProtocol?

    private func update(_ limits:PowerLimits?=nil, diagnostic:CPUStatus?=nil) {
        var current=reading
        current.thermal=ProcessInfo.processInfo.thermalState
        if let limits {current.apply(limits)}
        if let diagnostic {current.diagnostic=diagnostic}
        if current != reading {reading=current}
    }
    func setVisible(_ visible:Bool, occluded:Bool=false) {
        if !visible && !occluded {continuity=CPUEvidence.Continuity()}
        guard visible != (session != nil) else {return}
        if visible {
            let current=Session()
            current.reference=continuity.take(at:ProcessInfo.processInfo.systemUptime)
            session=current
            update(diagnostic:current.reference == nil ? nil:.sampling)
            observer=NotificationCenter.default.addObserver(
                forName:ProcessInfo.thermalStateDidChangeNotification,object:nil,queue:.main
            ) { [weak self] _ in
                guard let self, self.session != nil else {return}
                self.update()
                self.refresh()
            }
            refresh()
        } else {
            continuity.hide(at:ProcessInfo.processInfo.systemUptime,temporary:occluded)
            if let observer {NotificationCenter.default.removeObserver(observer);self.observer=nil}
            if let old=session {old.cancel();queue.async {old.close()}}
            session=nil
            reading=Throttling()
        }
    }
    func refresh(_ input:Input?=nil) {
        guard let current=session,!current.busy else {return}
        current.busy=true
        queue.async { [weak self] in
            guard current.active else {return}
            let limits=current.read()
            let diagnostic=current.cpu(input)
            let reference=current.reference
            DispatchQueue.main.async { [weak self] in
                guard let self,self.session === current else {return}
                current.busy=false
                self.continuity.latest=reference
                self.update(limits,diagnostic:diagnostic)
            }
        }
    }
    deinit {
        if let observer {NotificationCenter.default.removeObserver(observer)}
        if let old=session {old.cancel();queue.async {old.close()}}
    }
}

#endif

struct ThrottleLabels {
    let title,clear,active,cpu,speed,scheduler,gpu,note:String
}

extension Strings {
    var throttle:ThrottleLabels {
        switch self {
        case .en: return ThrottleLabels(title:"Throttling",clear:"Not detected",active:"Active",cpu:"CPU limit confirmed",
            speed:"CPU speed limit",scheduler:"CPU time limit",gpu:"GPU thermal limit",
            note:"macOS may not report every slowdown. CPU limits can also reflect power management.")
        case .ru: return ThrottleLabels(title:"Троттлинг",clear:"Не обнаружен",active:"Активен",cpu:"Лимит CPU подтверждён",
            speed:"Лимит частоты CPU",scheduler:"Лимит времени CPU",gpu:"Тепловой лимит GPU",
            note:"macOS сообщает не обо всех замедлениях. Ограничения CPU могут быть связаны и с питанием.")
        case .de: return ThrottleLabels(title:"Drosselung",clear:"Nicht erkannt",active:"Aktiv",cpu:"CPU-Limit bestätigt",
            speed:"CPU-Taktlimit",scheduler:"CPU-Zeitlimit",gpu:"Thermisches GPU-Limit",
            note:"macOS meldet nicht jede Drosselung. Auch die Energieverwaltung kann die CPU begrenzen.")
        case .es: return ThrottleLabels(title:"Limitación térmica",clear:"No detectada",active:"Activa",cpu:"Límite de CPU confirmado",
            speed:"Límite de frecuencia de CPU",scheduler:"Límite de tiempo de CPU",gpu:"Límite térmico de GPU",
            note:"macOS no siempre informa de las ralentizaciones. La gestión de energía también puede limitar la CPU.")
        case .fr: return ThrottleLabels(title:"Bridage thermique",clear:"Non détecté",active:"Actif",cpu:"Limite CPU confirmée",
            speed:"Limite de fréquence du CPU",scheduler:"Limite de temps CPU",gpu:"Limite thermique du GPU",
            note:"macOS ne signale pas tous les ralentissements. La gestion de l’énergie peut aussi limiter le CPU.")
        case .it: return ThrottleLabels(title:"Limitazione termica",clear:"Non rilevata",active:"Attiva",cpu:"Limite CPU confermato",
            speed:"Limite frequenza CPU",scheduler:"Limite tempo CPU",gpu:"Limite termico GPU",
            note:"macOS può non segnalare tutti i rallentamenti. Anche la gestione energetica può limitare la CPU.")
        case .pl: return ThrottleLabels(title:"Ograniczenie termiczne",clear:"Nie wykryto",active:"Aktywne",cpu:"Potwierdzony limit CPU",
            speed:"Limit taktowania CPU",scheduler:"Limit czasu CPU",gpu:"Limit termiczny GPU",
            note:"macOS nie zgłasza każdego spowolnienia. Zarządzanie energią może również ograniczać CPU.")
        case .pt: return ThrottleLabels(title:"Limitação térmica",clear:"Não detetada",active:"Ativa",cpu:"Limite de CPU confirmado",
            speed:"Limite de frequência da CPU",scheduler:"Limite de tempo da CPU",gpu:"Limite térmico da GPU",
            note:"O macOS pode omitir algumas reduções de desempenho. A gestão de energia também pode limitar a CPU.")
        case .tr: return ThrottleLabels(title:"Isıl kısıtlama",clear:"Algılanmadı",active:"Etkin",cpu:"CPU sınırı doğrulandı",
            speed:"CPU hız sınırı",scheduler:"CPU süre sınırı",gpu:"GPU ısıl sınırı",
            note:"macOS her yavaşlamayı bildirmeyebilir. Güç yönetimi de CPU’yu sınırlayabilir.")
        case .uk: return ThrottleLabels(title:"Тротлінг",clear:"Не виявлено",active:"Активний",cpu:"Ліміт CPU підтверджено",
            speed:"Ліміт частоти CPU",scheduler:"Ліміт часу CPU",gpu:"Тепловий ліміт GPU",
            note:"macOS повідомляє не про всі сповільнення. Обмеження CPU також можуть бути пов’язані з живленням.")
        case .hy: return ThrottleLabels(title:"Թրոթլինգ",clear:"Չի հայտնաբերվել",active:"Ակտիվ է",cpu:"CPU-ի սահմանը հաստատված է",
            speed:"CPU-ի հաճախության շեմ",scheduler:"CPU-ի ժամանակի շեմ",gpu:"GPU-ի ջերմային շեմ",
            note:"macOS-ը միշտ չէ, որ հայտնում է դանդաղման մասին։ Էներգիայի կառավարումը նույնպես կարող է սահմանափակել CPU-ն։")
        case .hi: return ThrottleLabels(title:"थर्मल थ्रॉटलिंग",clear:"पता नहीं चला",active:"सक्रिय",cpu:"CPU सीमा की पुष्टि हुई",
            speed:"CPU गति की सीमा",scheduler:"CPU समय की सीमा",gpu:"GPU की तापीय सीमा",
            note:"macOS हर बार गति कम होने की सूचना नहीं देता। ऊर्जा प्रबंधन भी CPU को सीमित कर सकता है।")
        case .zhHans: return ThrottleLabels(title:"降频",clear:"未检测到",active:"正在降频",cpu:"已确认 CPU 受限",
            speed:"CPU 频率上限",scheduler:"CPU 时间上限",gpu:"GPU 温控限制",
            note:"macOS 可能不会报告所有降速情况。电源管理也可能限制 CPU 性能。")
        case .zhHant: return ThrottleLabels(title:"降頻",clear:"未偵測到",active:"正在降頻",cpu:"已確認 CPU 受限",
            speed:"CPU 頻率上限",scheduler:"CPU 時間上限",gpu:"GPU 溫控限制",
            note:"macOS 可能不會回報所有降速情形。電源管理也可能限制 CPU 效能。")
        case .ja: return ThrottleLabels(title:"スロットリング",clear:"検出なし",active:"作動中",cpu:"CPU 制限を確認",
            speed:"CPU 速度の上限",scheduler:"CPU 時間の上限",gpu:"GPU の熱による制限",
            note:"macOS がすべての速度低下を報告するとは限りません。電源管理によって CPU が制限される場合もあります。")
        case .ko: return ThrottleLabels(title:"스로틀링",clear:"감지되지 않음",active:"작동 중",cpu:"CPU 제한 확인됨",
            speed:"CPU 속도 제한",scheduler:"CPU 시간 제한",gpu:"GPU 발열 제한",
            note:"macOS가 모든 성능 저하를 보고하지는 않습니다. 전원 관리로 인해 CPU가 제한될 수도 있습니다.")
        }
    }
}

// Experimental CPU diagnostics are shown separately from macOS ceilings.
struct CPULabels {
    let title,idle,sampling,signal,slowdown,likely,note:String
    init(_ title:String,_ idle:String,_ sampling:String,_ signal:String,_ slowdown:String,_ likely:String,_ note:String) {
        self.title=title;self.idle=idle;self.sampling=sampling;self.signal=signal;self.slowdown=slowdown;self.likely=likely;self.note=note
    }
}
extension Strings {
    var cpuDiagnostic:CPULabels {
        switch self {
        case .en: return CPULabels("CPU under load","Waiting for load","Sampling…","CPU limit signal","CPU slowdown","Likely (CPU)",
            "Boreal estimates slowdowns from busy cores’ performance states. Heat makes thermal throttling more likely. Power limits and workload changes can affect this estimate.")
        case .ru: return CPULabels("Проверка CPU","Ждём нагрузки","Сбор данных…","Сигнал ограничения CPU","Снижение производительности","Вероятен (CPU)",
            "Boreal оценивает снижение по состояниям загруженных ядер. При сильном нагреве возможен троттлинг. На результат также влияют питание и смена задачи.")
        case .de: return CPULabels("CPU unter Last","Warte auf Last","Messung…","CPU-Limitsignal","Leistungsabfall","Wahrscheinlich (CPU)",
            "Experimentell. CPU-Signale können am Stromlimit liegen. Ein anhaltender Abfall bei Hitze deutet auf Drosselung hin. Kurze Ereignisse können fehlen.")
        case .es: return CPULabels("CPU bajo carga","Esperando carga","Midiendo…","Señal de límite CPU","Caída del rendimiento","Probable (CPU)",
            "Estimación experimental. La señal puede deberse a límites de potencia. Una caída sostenida con calor sugiere limitación térmica. Puede omitir episodios breves.")
        case .fr: return CPULabels("CPU en charge","En attente de charge","Mesure…","Signal de limite CPU","Baisse de performances","Probable (CPU)",
            "Estimation expérimentale. La puissance peut limiter le CPU. Une baisse durable à chaud suggère un bridage thermique. Les épisodes brefs peuvent passer inaperçus.")
        case .it: return CPULabels("CPU sotto carico","In attesa di carico","Misurazione…","Segnale limite CPU","Calo di prestazioni","Probabile (CPU)",
            "Stima sperimentale. Il segnale può indicare limiti di potenza. Un calo prolungato a caldo suggerisce un limite termico. I casi brevi possono sfuggire.")
        case .pl: return CPULabels("CPU pod obciążeniem","Czeka na obciążenie","Pomiar…","Sygnał limitu CPU","Spadek wydajności","Prawdopodobne (CPU)",
            "Ocena eksperymentalna. Sygnał może wynikać z limitu mocy. Długotrwały spadek przy wysokiej temperaturze sugeruje ograniczenie termiczne. Krótkie zdarzenia mogą umknąć.")
        case .pt: return CPULabels("CPU sob carga","A aguardar carga","A medir…","Sinal de limite CPU","Quebra de desempenho","Provável (CPU)",
            "Estimativa experimental. O sinal pode indicar um limite de potência. Uma queda contínua com calor sugere limitação térmica. Episódios breves podem passar despercebidos.")
        case .tr: return CPULabels("Yük altındaki CPU","Yük bekleniyor","Ölçülüyor…","CPU sınır sinyali","Performans düşüşü","Olası (CPU)",
            "Deneysel tahmin. Sinyal güç sınırından kaynaklanabilir. Isı artışıyla kalıcı düşüş ısıl kısıtlamaya işaret edebilir. Kısa olaylar gözden kaçabilir.")
        case .uk: return CPULabels("CPU під навантаженням","Очікування","Збір даних…","Сигнал ліміту CPU","Зниження продуктивності","Імовірний (CPU)",
            "Експериментальна оцінка. Сигнал може вказувати на обмеження живлення. Тривале зниження під час нагрівання свідчить про можливий тротлінг. Короткі події можна пропустити.")
        case .hy: return CPULabels("CPU բեռնվածություն","Սպասում է բեռի","Չափում…","CPU սահմանափակում","Արտադրողականության անկում","Հավանական է (CPU)",
            "Փորձնական գնահատում։ Ազդանշանը կարող է կապված լինել սնուցման հետ։ Տաքացման ժամանակ կայուն անկումը հուշում է ջերմային սահմանափակման մասին։ Կարճ դեպքերը կարող են չնկատվել։")
        case .hi: return CPULabels("लोड में CPU","लोड की प्रतीक्षा","माप जारी…","CPU सीमा संकेत","प्रदर्शन में गिरावट","संभावित (CPU)",
            "प्रायोगिक अनुमान। संकेत बिजली की सीमा से जुड़ा हो सकता है। गर्मी के साथ लगातार गिरावट थर्मल थ्रॉटलिंग का संकेत है। छोटी घटनाएँ छूट सकती हैं।")
        case .zhHans: return CPULabels("CPU 负载检测","等待负载","正在采样…","CPU 限制信号","性能下降","可能降频 (CPU)",
            "实验性估算。CPU 信号可能源于功耗限制。高温下持续性能下降可能表示热降频。短暂的限制可能无法检测到。")
        case .zhHant: return CPULabels("CPU 負載偵測","等待負載","取樣中…","CPU 限制訊號","效能下降","可能降頻 (CPU)",
            "實驗性估算。CPU 訊號可能來自功耗限制。高溫下效能持續下降可能表示熱降頻。短暫的限制可能無法偵測。")
        case .ja: return CPULabels("負荷時のCPU","負荷待ち","計測中…","CPU制限の兆候","パフォーマンス低下","可能性あり (CPU)",
            "試験的な推定です。電力制限でも信号が生じます。高温時に性能低下が続くと熱制限の可能性があります。短時間の制限は検出できない場合があります。")
        case .ko: return CPULabels("부하 시 CPU","부하 대기 중","측정 중…","CPU 제한 신호","성능 저하","가능성 있음 (CPU)",
            "실험적 추정치입니다. 전력 제한으로도 신호가 발생할 수 있습니다. 발열 시 성능 저하가 지속되면 열 제한일 수 있습니다. 짧은 제한은 감지되지 않을 수 있습니다.")
        }
    }
}

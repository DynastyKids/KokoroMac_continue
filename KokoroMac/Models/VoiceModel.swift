import Foundation

struct Voice: Identifiable, Hashable {
    let id: String
    let name: String
    let langCode: String
    let grade: String
    let category: String

    var languageName: String {
        switch category {
        case "US": return "American English"
        case "UK": return "British English"
        default: return "Mandarin Chinese"
        }
    }
}

struct VoiceLibrary {
    static let availableVoices: [Voice] = [
        // American English
        Voice(id: "af_heart", name: "Heart 🚺", langCode: "a", grade: "A", category: "US"),
        Voice(id: "af_bella", name: "Bella 🚺", langCode: "a", grade: "A-", category: "US"),
        Voice(id: "af_nicole", name: "Nicole 🚺", langCode: "a", grade: "B-", category: "US"),
        Voice(id: "af_aoede", name: "Aoede 🚺", langCode: "a", grade: "C+", category: "US"),
        Voice(id: "af_kore", name: "Kore 🚺", langCode: "a", grade: "C+", category: "US"),
        Voice(id: "af_sarah", name: "Sarah 🚺", langCode: "a", grade: "C+", category: "US"),
        Voice(id: "am_fenrir", name: "Fenrir 🚹", langCode: "a", grade: "C+", category: "US"),
        Voice(id: "am_michael", name: "Michael 🚹", langCode: "a", grade: "C+", category: "US"),
        Voice(id: "am_puck", name: "Puck 🚹", langCode: "a", grade: "C+", category: "US"),
        
        // British English
        Voice(id: "bf_emma", name: "Emma 🚺", langCode: "b", grade: "B-", category: "UK"),
        Voice(id: "bf_isabella", name: "Isabella 🚺", langCode: "b", grade: "C", category: "UK"),
        Voice(id: "bm_fable", name: "Fable 🚹", langCode: "b", grade: "C", category: "UK"),
        Voice(id: "bm_george", name: "George 🚹", langCode: "b", grade: "C", category: "UK"),

        Voice(id: "zf_001", name: "Chinese 001 🚺", langCode: "z", grade: "", category: "ZH"),
        Voice(id: "zm_010", name: "Chinese 010 🚹", langCode: "z", grade: "", category: "ZH")
    ]
}

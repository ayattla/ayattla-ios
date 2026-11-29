import SwiftUI
import AyatDesign
import AyatContent

/// «الفهرس» of the mushaf (same as Android): jump to a surah, a juz or a page number.
struct MushafIndexSheet: View {
    let current: Int
    let onPage: (Int) -> Void
    @State private var tab = 0
    @State private var pageText = ""
    @State private var query = ""
    private let lib = ContentLibrary.shared

    var body: some View {
        NavigationStack {
            List {
                Section {
                    HStack {
                        TextField("رقم الصفحة (1 إلى 604)", text: $pageText).keyboardType(.numberPad)
                        Button("اذهب") { if let n = Int(pageText), (1...604).contains(n) { onPage(n) } }
                            .disabled(!(Int(pageText).map { (1...604).contains($0) } ?? false))
                    }
                    TextField("ابحث بكلمة من الآية", text: $query)
                    Picker("", selection: $tab) { Text("السور").tag(0); Text("الأجزاء").tag(1) }.pickerStyle(.segmented)
                }
                if query.trimmingCharacters(in: .whitespaces).count >= 2 {
                    // Search the Quran text and jump to the page of an ayah.
                    let found = ((try? lib.store?.search(query.trimmingCharacters(in: .whitespaces), limit: 50)) ?? []).filter { $0.page != nil }
                    Section(found.isEmpty ? "ما فيه نتائج" : "\(Num.int(found.count)) نتيجة") {
                        ForEach(Array(found.enumerated()), id: \.offset) { _, a in
                            Button { onPage(a.page ?? 1) } label: {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(a.textUthmani).font(.custom(ContentLibrary.mushafFont, size: 18)).lineLimit(2).foregroundStyle(Brand.ink)
                                    Text("\(lib.surah(a.surah)?.namePlain ?? "") \(Num.int(a.ayah)) · صفحة \(Num.int(a.page ?? 1))").font(.ui(.caption)).foregroundStyle(Brand.muted)
                                }
                            }
                        }
                    }
                } else if tab == 0 {
                    let starts = lib.surahs.map { $0.pageStart ?? 1 }
                    ForEach(Array(lib.surahs.enumerated()), id: \.offset) { i, s in
                        let p = starts[i], next = i + 1 < starts.count ? starts[i + 1] : 605
                        row("\(Num.int(s.id)). سورة \(s.namePlain)", page: p, here: p <= current && next > current)
                    }
                } else {
                    let juz = MushafMarks.juz(of: current)
                    ForEach(1...30, id: \.self) { j in row("الجزء \(Num.int(j))", page: MushafMarks.pages(juz: j).0, here: j == juz) }
                }
            }
            .navigationTitle("فهرس المصحف")
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    private func row(_ title: String, page: Int, here: Bool) -> some View {
        Button { onPage(page) } label: {
            HStack {
                Text(title).foregroundStyle(here ? Brand.primaryInk : Brand.ink)
                Spacer()
                Text(here ? "أنت هنا" : "صفحة \(Num.int(page))").font(.ui(.caption)).foregroundStyle(here ? Brand.primaryInk : Brand.muted)
            }
        }
    }
}

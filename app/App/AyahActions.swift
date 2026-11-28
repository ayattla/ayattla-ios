import SwiftUI
import UIKit
import AyatDesign
import AyatContent

struct AyahActions: View {
    let position: RecitationPlayer.Position
    let isFavorite: Bool
    let canListen: Bool
    let onListen: () -> Void
    let onFavorite: () -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var tafsir: String?
    @State private var tafsirFailed = false

    var body: some View {
        let text = (try? ContentLibrary.shared.store?.ayat(surah: position.surah, from: position.ayah, to: position.ayah))?.first?.textUthmani ?? ""
        let share = "﴿\(text)﴾ \(QuranText.reference(position))"
        NavigationStack {
            List {
Group {
                Section {
                    Text(text).font(.custom(ContentLibrary.mushafFont, size: 21, relativeTo: .body))
                        .lineSpacing(8).padding(.vertical, 6)
                }
                // التفسير الميسر for this ayah (fetched once, then kept on the device), as on Android.
                Section("التفسير الميسر") {
                    if let tafsir { Text(tafsir).font(.ui(.body)).lineSpacing(4) }
                    else if tafsirFailed { Text("تعذر جلب التفسير، يحتاج اتصال بالإنترنت أول مرة").font(.ui(.subheadline)).foregroundStyle(Brand.muted) }
                    else { Text("جار جلب التفسير…").font(.ui(.subheadline)).foregroundStyle(Brand.muted) }
                }
                Section {
                    NavigationLink { AyahPathView(surah: position.surah, ayah: position.ayah) } label: {
                        Label("مسار الآية: استمع وافهم واحفظ", systemImage: "graduationcap")
                    }
                    if canListen {
                        Button { onListen() } label: { Label("استمع من هنا", systemImage: "play.fill") }
                    }
                    Button {
                        onFavorite(); dismiss()
                    } label: {
                        Label(isFavorite ? "أزل من المفضلة" : "أضف للمفضلة", systemImage: isFavorite ? "heart.slash" : "heart")
                    }
                    Button {
                        UIPasteboard.general.string = share; dismiss()
                    } label: { Label("نسخ الآية", systemImage: "doc.on.doc") }
                    ShareLink(item: share) { Label("مشاركة", systemImage: "square.and.arrow.up") }
                    NavigationLink { AyahCardView(surah: position.surah, from: position.ayah) } label: {
                        Label("اصنع بطاقة", systemImage: "rectangle.portrait")
                    }
                }
            
}.listRowBackground(Brand.surface)
}
            .brandScreen()
            .navigationTitle(QuranText.reference(position))
            .navigationBarTitleDisplayMode(.inline)
            .task(id: "\(position.surah):\(position.ayah)") {
                if let c = try? await QF.words(chapter: position.surah, lang: "en"),
                   let t = c.verses.first(where: { $0.n == position.ayah || $0.key == "\(position.surah):\(position.ayah)" })?.tafsir {
                    tafsir = t
                } else { tafsirFailed = true }
            }
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("تم") { dismiss() } } }
        }
    }
}

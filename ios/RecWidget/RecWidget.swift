import WidgetKit
import SwiftUI

/// タイムライン更新は不要（静的な起動ボタンのため）。
struct RecProvider: TimelineProvider {
    func placeholder(in context: Context) -> RecEntry {
        RecEntry(date: Date())
    }

    func getSnapshot(in context: Context, completion: @escaping (RecEntry) -> Void) {
        completion(RecEntry(date: Date()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<RecEntry>) -> Void) {
        // 一度だけ表示すれば十分なので never ポリシー。
        let timeline = Timeline(entries: [RecEntry(date: Date())], policy: .never)
        completion(timeline)
    }
}

struct RecEntry: TimelineEntry {
    let date: Date
}

/// ウィジェットのUI（SwiftUI）。タップで sctlightrec://record を開き Flutter を起動する。
struct RecWidgetEntryView: View {
    var entry: RecProvider.Entry

    var body: some View {
        ZStack {
            Color.black
            VStack(spacing: 4) {
                Image(systemName: "record.circle")
                    .font(.system(size: 28, weight: .bold))
                    .foregroundColor(.red)
                Text("REC")
                    .font(.headline)
                    .foregroundColor(.white)
            }
        }
        // ウィジェットタップ時にアプリを URL スキームで起動する。
        .widgetURL(URL(string: "sctlightrec://record"))
        .containerBackground(for: .widget) {
            Color.black
        }
    }
}

@main
struct RecWidget: Widget {
    let kind: String = "RecWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: RecProvider()) { entry in
            RecWidgetEntryView(entry: entry)
        }
        .configurationDisplayName("sct-light-rec")
        .description("タップして暗転録画を起動します。")
        .supportedFamilies([.systemSmall])
    }
}

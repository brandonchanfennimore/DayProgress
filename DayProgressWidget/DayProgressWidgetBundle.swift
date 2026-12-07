import WidgetKit
import SwiftUI

@main
struct DayProgressWidgetBundle: WidgetBundle {
    init() { PaperMono.register() }

    var body: some Widget {
        DayProgressWidget()
        LockScreenWidget()
        TimerLiveActivity()
    }
}

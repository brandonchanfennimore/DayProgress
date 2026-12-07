import WidgetKit
import SwiftUI

@main
struct DayProgressWidgetBundle: WidgetBundle {
    var body: some Widget {
        DayProgressWidget()
        LockScreenWidget()
        TimerLiveActivity()
    }
}

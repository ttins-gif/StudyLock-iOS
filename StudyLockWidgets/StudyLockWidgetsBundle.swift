import WidgetKit
import SwiftUI

@main
struct StudyLockWidgetsBundle: WidgetBundle {
    var body: some Widget {
        StudyLockWidget()
        if #available(iOS 16.2, *) {
            StudyLockLiveActivity()
        }
    }
}

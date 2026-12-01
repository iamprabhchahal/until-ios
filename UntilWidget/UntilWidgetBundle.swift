import SwiftUI
import WidgetKit

@main
public struct UntilWidgetBundle: WidgetBundle {
    public init() {}

    public var body: some Widget {
        CountdownWidget()
    }
}

import Foundation
import Testing

@Test func appRunsWithoutADockIcon() {
  #expect(Bundle.main.object(forInfoDictionaryKey: "LSUIElement") as? Bool == true)
}

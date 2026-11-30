import ActivityKit
import UIKit
import WebKit
import XCTest
@testable import Deadset

@MainActor
final class RestIntegrationTests: XCTestCase {
    // Run in the app process so this exercises its actual bundled page and WebKit bridge.
    func testRestSelectionReplacementAndFinish() async throws {
        let scene = try XCTUnwrap(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let controller = try XCTUnwrap(scene.windows.first(where: { $0.isKeyWindow })?.rootViewController)
        let web = try XCTUnwrap(controller.view.subviews.compactMap { $0 as? WKWebView }.first)
        var ready = false
        for _ in 0..<100 {
            if (try? await web.evaluateJavaScript("Boolean(document.querySelector('[data-rest]'))")) as? Bool == true {
                ready = true
                break
            }
            try await Task.sleep(for: .milliseconds(100))
        }
        XCTAssertTrue(ready)
        let artworkWidth = try await web.callAsyncJavaScript("""
            const background = getComputedStyle(document.querySelector('.hero'), '::before').backgroundImage
            const image = new Image()
            image.src = background.slice(4, -1).replaceAll('"', '')
            await image.decode()
            return image.naturalWidth
            """, arguments: [:], in: nil, contentWorld: .page)
        XCTAssertEqual(artworkWidth as? Int, 1100)
        let message = "return await window.webkit.messageHandlers.deadset.postMessage({action:'current'})"
        for duration in [60, 90, 120] {
            _ = try await web.evaluateJavaScript("document.querySelector('[data-rest=\"\(duration)\"]').click(); true")
            let value = try await web.callAsyncJavaScript(message, arguments: [:], in: nil, contentWorld: .page)
            let end = try XCTUnwrap(value as? Double) / 1000
            XCTAssertEqual(end - Date().timeIntervalSince1970, Double(duration), accuracy: 4)
            if ActivityAuthorizationInfo().areActivitiesEnabled {
                let activities = Activity<RestAttributes>.activities
                XCTAssertEqual(activities.count, 1)
                let activity = try XCTUnwrap(activities.first)
                XCTAssertEqual(activity.content.state.end.timeIntervalSince1970, end, accuracy: 0.1)
            }
        }
        _ = try await web.evaluateJavaScript("""
            const reps = document.querySelector('[data-field="reps"]')
            reps.value = '8'
            reps.dispatchEvent(new Event('input', {bubbles:true}))
            document.getElementById('finishWorkout').click(); true
            """)
        let stopped = try await web.callAsyncJavaScript(message, arguments: [:], in: nil, contentWorld: .page)
        XCTAssertEqual(stopped as? Double, 0)
        XCTAssertTrue(Activity<RestAttributes>.activities.isEmpty)
    }
}

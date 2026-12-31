import XCTest

/// 真机 UI 回归的前置门槛：在 iOS Simulator 上真实点按 4 个 tab 与登录入口，
/// 捕获「TabView 横滑手势吞底栏点击」「根容器超宽导致命中错位」这类编译/网络测试查不出的故障。
final class YinyueUITests: XCTestCase {
    func testTabsTapAndLoginSheet() throws {
        let app = XCUIApplication()
        app.launch()

        XCTAssertTrue(app.staticTexts["专属精选"].waitForExistence(timeout: 20), "探索页未出现")

        // 逐一点按底栏，断言页面确实切换（而不是只能左右滑）
        app.buttons["tab_1"].tap()
        XCTAssertTrue(app.staticTexts["最近添加"].waitForExistence(timeout: 5), "点资料库 tab 无反应")

        app.buttons["tab_2"].tap()
        XCTAssertTrue(app.staticTexts["实验性功能"].waitForExistence(timeout: 5), "点我的 tab 无反应")

        app.buttons["tab_3"].tap()
        XCTAssertTrue(app.staticTexts["分类浏览"].waitForExistence(timeout: 5), "点搜索 tab 无反应")

        app.buttons["tab_0"].tap()
        XCTAssertTrue(app.staticTexts["专属精选"].waitForExistence(timeout: 5), "点探索 tab 无反应")

        // 点「我的」→ 登录入口 → 登录 Sheet 出现二维码提示
        app.buttons["tab_2"].tap()
        XCTAssertTrue(app.staticTexts["实验性功能"].waitForExistence(timeout: 5))
        app.buttons["扫码登录"].tap()
        XCTAssertTrue(app.staticTexts["登录账号"].waitForExistence(timeout: 8), "登录 Sheet 未出现")

        app.buttons["完成"].tap()
        XCTAssertTrue(app.buttons["tab_0"].waitForExistence(timeout: 5))
    }
}

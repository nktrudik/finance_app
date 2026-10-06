import XCTest

final class FinlyUITests: XCTestCase {
    private var app: XCUIApplication!
    override func setUpWithError() throws {
        continueAfterFailure = false
        addUIInterruptionMonitor(withDescription: "Системный запрос сохранения демо-пароля") { alert in
            if alert.buttons["Не сейчас"].exists { alert.buttons["Не сейчас"].tap(); return true }
            if alert.buttons["Not Now"].exists { alert.buttons["Not Now"].tap(); return true }
            return false
        }
        app = XCUIApplication()
        app.launchArguments = ["--uitesting", "--uitesting-reset"]
        app.launch()
    }
    private func enterDemo() {
        let demo = app.buttons["demoLogin"]
        XCTAssertTrue(demo.waitForExistence(timeout: 10)); demo.tap()
        let finish = app.buttons["finishOnboarding"]
        if !finish.isHittable { app.swipeUp() }
        XCTAssertTrue(finish.waitForExistence(timeout: 5)); finish.tap()
        XCTAssertTrue(app.tabBars.buttons["Обзор"].waitForExistence(timeout: 5))
    }
    func testDemoOnboardingAssistantHistoryAndRelaunch() {
        enterDemo()
        app.buttons["openAssistant"].tap()
        XCTAssertTrue(app.tabBars.buttons["Чат"].exists)
        app.buttons["prompt-Сколько я потратил?"].tap()
        XCTAssertTrue(app.staticTexts["Сколько я потратил?"].firstMatch.exists)
        app.tabBars.buttons["Обзор"].tap()
        app.tabBars.buttons["Чат"].tap()
        XCTAssertTrue(app.staticTexts["Сколько я потратил?"].firstMatch.exists)
        app.tabBars.buttons["Обзор"].tap()
        app.terminate()
        app.launchArguments = ["--uitesting"]
        app.launch()
        XCTAssertTrue(app.tabBars.buttons["Обзор"].waitForExistence(timeout: 10))
        XCTAssertFalse(app.buttons["finishOnboarding"].exists)
    }
    func testInvalidLoginThenValidLoginAndLogout() {
        app.buttons["Войти по логину"].tap()
        app.textFields["username"].tap(); app.textFields["username"].typeText("demo")
        app.secureTextFields["password"].tap(); app.secureTextFields["password"].typeText("wrong")
        app.buttons["signIn"].tap()
        XCTAssertTrue(app.staticTexts["Проверь логин и пароль. Для демо: demo / finly2026."].waitForExistence(timeout: 3))
        app.buttons["Заполнить реквизиты"].tap(); app.buttons["signIn"].tap()
        let finish = app.buttons["finishOnboarding"]
        if !finish.isHittable { app.swipeUp() }; finish.tap()
        app.tabBars.buttons["Профиль"].tap()
        for _ in 0..<4 where !app.buttons["logout"].isHittable { app.swipeUp() }
        app.buttons["logout"].tap(); app.buttons["Выйти"].tap()
        XCTAssertTrue(app.buttons["demoLogin"].waitForExistence(timeout: 5))
    }
    func testMembershipSelectionPersistsWithoutPayment() {
        enterDemo()
        app.tabBars.buttons["Профиль"].tap()
        app.buttons["openSubscription"].tap()
        XCTAssertTrue(app.staticTexts["Демо-выбор, без оплаты"].exists || app.buttons["plan-plus"].waitForExistence(timeout: 5))
        app.segmentedControls["billingPeriod"].buttons["Месяц"].tap()
        let pro = app.buttons["plan-pro"]
        for _ in 0..<3 where !pro.isHittable { app.swipeUp() }
        pro.tap()
        app.buttons["activatePlan"].tap()
        XCTAssertTrue(app.alerts["Finly Pro выбран"].waitForExistence(timeout: 5))
        app.alerts.buttons["Отлично"].tap()
        XCTAssertTrue(app.buttons["openSubscription"].label.contains("Pro"))
        app.terminate(); app.launchArguments = ["--uitesting"]; app.launch()
        app.tabBars.buttons["Профиль"].tap()
        XCTAssertTrue(app.buttons["openSubscription"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["openSubscription"].label.contains("Pro"))
        app.buttons["openSubscription"].tap()
        XCTAssertTrue(app.buttons["activatePlan"].label.contains("Текущий тариф"))
        XCTAssertFalse(app.buttons["activatePlan"].isEnabled)
    }
    func testAddOperationPersistsAndCanBeDeleted() {
        enterDemo()
        app.tabBars.buttons["Операции"].tap(); app.buttons["addTransaction"].tap()
        app.textFields["transactionAmount"].tap(); app.textFields["transactionAmount"].typeText("123,45")
        app.textFields["transactionDescription"].tap(); app.textFields["transactionDescription"].typeText("Тестовая покупка")
        app.buttons["Готово"].tap()
        app.buttons["saveTransaction"].tap()
        XCTAssertTrue(app.descendants(matching: .any).matching(identifier: "transaction-Тестовая покупка").firstMatch.waitForExistence(timeout: 5))
        app.terminate(); app.launchArguments = ["--uitesting"]; app.launch()
        app.tabBars.buttons["Операции"].tap()
        let item = app.descendants(matching: .any).matching(identifier: "transaction-Тестовая покупка").firstMatch
        XCTAssertTrue(item.waitForExistence(timeout: 5)); item.tap()
        app.buttons["Удалить операцию"].tap(); app.buttons["Удалить"].tap()
        XCTAssertFalse(app.descendants(matching: .any).matching(identifier: "transaction-Тестовая покупка").firstMatch.exists)
    }
}

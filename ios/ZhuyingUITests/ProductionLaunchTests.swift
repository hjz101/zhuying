import XCTest

final class ProductionLaunchTests: XCTestCase {
    @MainActor func testProductionSourceBasicEditAndDisableSurviveRestart() {
        continueAfterFailure = false
        let app = XCUIApplication(); app.launchArguments = ["--ui-testing", "--production", "--native-source-fixtures"]; app.launch(); app.openFolioShelfUnlessStorageAlert()
        func openSources() {
            app.folioNavigation.buttons["设置"].tap()
            let source = app.buttons["profileSources"]
            for _ in 0..<8 { if source.isHittable { break }; app.swipeUp() }
            source.tap(); XCTAssertTrue(app.buttons["source-row-shushan"].waitForExistence(timeout: 5))
        }
        openSources()
        XCTAssertTrue(app.buttons["source-row-shushan"].label.contains("用户配置测试源"))
        app.buttons["source-row-shushan"].tap()
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "书源编辑")).firstMatch.tap()
        let name = app.textFields["sourceConfigName"]; XCTAssertTrue(name.waitForExistence(timeout: 5)); name.tap()
        XCTAssertEqual(name.value as? String, "用户配置测试源")
        name.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: "用户配置测试源".count) + "我的接口")
        app.switches["启用书源"].tap(); app.buttons["sourceConfigSave"].tap()
        XCTAssertTrue(app.staticTexts["已保存书源基本信息。"].waitForExistence(timeout: 5))
        app.terminate(); app.launchArguments = ["--ui-testing", "--production", "--native-source-fixtures", "--preserve-ui-test-state"]; app.launch(); app.openFolioShelfUnlessStorageAlert()
        openSources()
        XCTAssertTrue(app.buttons["source-row-shushan"].label.contains("我的接口"))
        XCTAssertFalse(app.buttons["source-row-shushan"].label.contains("用户配置测试源"), "Preserving state must not reapply the launch fixture")
        XCTAssertTrue(app.buttons["source-row-shushan"].label.contains("已停用"))
    }
    @MainActor func testProductionStatisticsAndAudioEntriesKeepTruthfulEmptyStates() {
        continueAfterFailure = false
        let app = XCUIApplication(); app.launchArguments = ["--ui-testing", "--production"]; app.launch(); app.openFolioShelfUnlessStorageAlert()
        XCTAssertTrue(app.staticTexts["这里还没有故事"].waitForExistence(timeout: 10))
        app.openFolioUtility("footprints")
        XCTAssertTrue(app.staticTexts["真实阅读记录 · 前台阅读，空闲 60 秒停止计时 · 朗读单独记录"].waitForExistence(timeout: 5))
        XCTAssertEqual(app.staticTexts["activityTotal"].label, "0 分钟")
        app.openReadingSpace()
        XCTAssertTrue(app.staticTexts["今天读了 · 实际记录"].waitForExistence(timeout: 5))
        let tools = app.buttons["allTools"]
        for _ in 0..<8 { if tools.isHittable { break }; app.swipeUp() }
        tools.tap()
        let search = app.searchFields.firstMatch; XCTAssertTrue(search.waitForExistence(timeout: 5)); search.tap(); search.typeText("系统朗读")
        app.buttons["feature-systemTTS"].tap()
        XCTAssertTrue(app.staticTexts["还没有可朗读的作品"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["narrationPlay"].isEnabled)
        XCTAssertFalse(app.buttons["切换演示朗读"].exists)
        XCTAssertFalse(app.buttons["demo-action-systemTTS-开始朗读"].exists)
    }
    @MainActor private func assertReaderText(_ value: String, app: XCUIApplication) {
        let rendered = expectation(for: NSPredicate(format: "value CONTAINS %@", value), evaluatedWith: app.textViews["continuousText"])
        wait(for: [rendered], timeout: 5)
    }
    @MainActor
    func testProductionOpenFailureCanRetryInPlace() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["--ui-testing", "--production", "--storage-retry-fixture"]
        app.launch(); app.openFolioShelfUnlessStorageAlert()
        let alert = app.alerts["本地记录提示"]
        XCTAssertTrue(alert.waitForExistence(timeout: 10))
        XCTAssertTrue(alert.staticTexts["书库读取或升级失败，原有文件和记录已保留，请重试。"].exists)
        alert.buttons["重试"].tap(); app.openFolioShelf()
        XCTAssertTrue(app.staticTexts["这里还没有故事"].waitForExistence(timeout: 10))
        let dismissed = expectation(for: NSPredicate(format: "exists == false"), evaluatedWith: app.alerts.firstMatch)
        wait(for: [dismissed], timeout: 5)
    }

    @MainActor
    func testProductionThemeSelectionSurvivesRestartUsingOriginalThemePage() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["--ui-testing", "--production", "--global-theme-fixtures"]
        app.launch(); app.openFolioShelfUnlessStorageAlert()
        XCTAssertTrue(app.staticTexts["这里还没有故事"].waitForExistence(timeout: 10))
        func openThemes() {
            app.folioNavigation.buttons["设置"].tap()
            let themes = app.buttons["profileThemes"]
            for _ in 0..<8 { if themes.isHittable { break }; app.swipeUp() }
            themes.tap()
            XCTAssertTrue(app.navigationBars["主题管理"].waitForExistence(timeout: 8))
        }
        openThemes()
        let night = app.buttons["globalTheme-zhuying.builtin.night"]
        for _ in 0..<8 { if night.isHittable { break }; app.swipeUp() }
        XCTAssertTrue(night.isHittable); night.tap()
        let apply = app.buttons["globalThemeApply"]
        for _ in 0..<8 { if apply.isHittable { break }; app.swipeUp() }
        apply.tap()
        XCTAssertTrue(app.staticTexts["globalThemeResult"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts["globalThemeResult"].label.contains("已应用"))
        app.navigationBars.buttons.element(boundBy: 0).tap()
        XCTAssertTrue(app.navigationBars["主题管理"].waitForExistence(timeout: 5))
        XCTAssertEqual(app.staticTexts["globalThemeCurrent"].label, "幻想夜航")
        XCUIDevice.shared.press(.home)
        XCTAssertTrue(app.wait(for: .runningBackground, timeout: 5))
        app.terminate()
        app.launchArguments = ["--ui-testing", "--production", "--global-theme-fixtures", "--preserve-ui-test-state"]
        app.launch(); app.openFolioShelfUnlessStorageAlert()
        XCTAssertTrue(app.staticTexts["这里还没有故事"].waitForExistence(timeout: 10))
        openThemes()
        XCTAssertTrue(app.staticTexts["globalThemeCurrent"].waitForExistence(timeout: 10))
        XCTAssertEqual(app.staticTexts["globalThemeCurrent"].label, "幻想夜航")
    }
    @MainActor
    func testLegacyLibraryMigratesAndRestartIgnoresStaleBrokenArchive() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["--ui-testing", "--production", "--legacy-library-fixtures"]
        app.launch(); app.openFolioShelfUnlessStorageAlert()
        let resume = app.buttons["continueReading"]
        XCTAssertTrue(resume.waitForExistence(timeout: 10)); resume.tap()
        XCTAssertEqual(app.staticTexts["chapterTitle"].label, "第二章 重逢")
        assertReaderText("升级前已经读到的真实段落。", app: app)
        XCTAssertFalse(app.buttons["dismissGestureGuide"].exists)
        app.buttons["readerSettings"].tap()
        XCTAssertTrue(app.navigationBars["阅读偏好"].waitForExistence(timeout: 5))
        app.buttons["完成"].tap()
        app.buttons["readerClose"].tap()
        app.terminate()
        app.launchArguments = ["--ui-testing", "--production", "--preserve-ui-test-state", "--corrupt-migrated-legacy-fixtures"]
        app.launch(); app.openFolioShelfUnlessStorageAlert()
        XCTAssertTrue(resume.waitForExistence(timeout: 10)); resume.tap()
        XCTAssertEqual(app.staticTexts["chapterTitle"].label, "第二章 重逢")
        assertReaderText("升级前已经读到的真实段落。", app: app)
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = "Production-Legacy-Migration-Restored"
        attachment.lifetime = .keepAlways
        add(attachment)
    }
    @MainActor
    func testProductionSourceLoginHasRealFieldsAndEmptyToolsDoNotCrash() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["--ui-testing", "--production", "--native-source-fixtures"]
        app.launch(); app.openFolioShelfUnlessStorageAlert()
        let groups = app.buttons["shelf-feature-shelf"]
        XCTAssertTrue(groups.waitForExistence(timeout: 10))
        groups.tap()
        XCTAssertTrue(app.buttons["createShelfGroup"].waitForExistence(timeout: 5))
        app.navigationBars.buttons.element(boundBy: 0).tap()
        app.folioNavigation.buttons["设置"].tap()
        let sources = app.buttons["profileSources"]
        if !sources.isHittable { app.swipeUp() }
        sources.tap()
        XCTAssertTrue(app.buttons["source-row-shushan"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.buttons["source-row-shushan"].label.contains("用户配置测试源"))
        XCTAssertTrue(app.buttons["sourceManage"].exists)
        app.buttons["source-row-shushan"].tap()
        XCTAssertTrue(app.buttons["sourceDetailLogin"].waitForExistence(timeout: 5))
        app.buttons["sourceDetailLogin"].tap()
        XCTAssertTrue(app.textFields["shushanHost"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.textFields["shushanEmail"].exists)
        XCTAssertTrue(app.secureTextFields["shushanPassword"].exists)
        XCTAssertFalse(app.buttons["shushanLogin"].isEnabled)
        XCTAssertFalse(app.staticTexts["界面演示 · 示例数据，本页不连接外部服务"].exists)
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = "Production-Native-User-Source-Login"
        attachment.lifetime = .keepAlways
        add(attachment)
    }
    @MainActor
    func testProductionEmptyShelfAndDemoRemainIsolatedWithSharedNavigation() {
        let app = XCUIApplication()
        app.launchArguments = ["--ui-testing", "--production"]
        app.launch(); app.openFolioShelfUnlessStorageAlert()
        XCTAssertTrue(app.buttons["shelf-category-novel"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts["这里还没有故事"].exists)
        XCTAssertFalse(app.buttons["continueReading"].exists)
        XCTAssertTrue(app.buttons["shelfUpdates"].exists, "Keep the Demo's update entry with truthful empty state")
        XCTAssertFalse(app.buttons["read-changfeng"].exists)
        let empty = XCTAttachment(screenshot: app.screenshot())
        empty.name = "Production-Empty-Shelf"
        empty.lifetime = .keepAlways
        add(empty)
        app.terminate()
        app.launchArguments = ["--ui-testing"]
        app.launch(); app.openFolioShelfUnlessStorageAlert()
        XCTAssertTrue(app.buttons["continueReading"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.buttons["shelfUpdates"].exists)
        app.terminate()
        app.launchArguments = ["--ui-testing", "--production", "--preserve-ui-test-state"]
        app.launch(); app.openFolioShelfUnlessStorageAlert()
        XCTAssertTrue(app.staticTexts["这里还没有故事"].waitForExistence(timeout: 10))
        XCTAssertFalse(app.buttons["continueReading"].exists)
    }
}

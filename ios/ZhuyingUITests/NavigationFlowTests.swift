import XCTest

final class NavigationFlowTests: XCTestCase {
    @MainActor private func launch(_ arguments: [String] = []) -> XCUIApplication {
        continueAfterFailure = false
        XCUIDevice.shared.orientation = .portrait
        let app = XCUIApplication()
        app.launchArguments = ["--ui-testing"] + arguments
        app.launch()
        XCTAssertTrue(app.otherElements["folioCover"].waitForExistence(timeout: 10))
        return app
    }
    @MainActor private func reveal(_ element: XCUIElement, in app: XCUIApplication) {
        for _ in 0..<12 {
            if element.isHittable { return }
            if element.exists && element.frame.minY < 100 { app.swipeDown() } else { app.swipeUp() }
        }
        XCTAssertTrue(element.isHittable, app.debugDescription)
    }
    @MainActor private func settings(_ app: XCUIApplication) {
        app.folioNavigation.buttons["设置"].tap()
        if app.navigationBars["底部导航"].exists { return }
        let entry = app.buttons["interfaceSettings"]
        reveal(entry, in: app); entry.tap()
        XCTAssertTrue(app.navigationBars["底部导航"].waitForExistence(timeout: 5))
    }
    @MainActor private func toggle(_ element: XCUIElement, in app: XCUIApplication) {
        reveal(element, in: app)
        element.coordinate(withNormalizedOffset: CGVector(dx: 0.94, dy: 0.5)).tap()
    }
    @MainActor private func capture(_ app: XCUIApplication, _ name: String) {
        let image = XCTAttachment(screenshot: app.screenshot()); image.name = name; image.lifetime = .keepAlways; add(image)
    }
    @MainActor func testFootprintsHeatmapPeriodsAndReadingFromToday() {
        let app = launch()
        app.openFolioUtility("footprints")
        XCTAssertTrue(app.segmentedControls["activityPeriod"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["activityComparison"].label.contains("昨天同时刻"))
        capture(app, "Footprints-Day")
        app.segmentedControls["activityPeriod"].buttons["周"].tap()
        XCTAssertTrue(app.staticTexts["activityComparison"].label.contains("上周同期"))
        XCTAssertEqual(app.staticTexts["activityRankingPeriod"].label, "按本周阅读时长排序")
        app.segmentedControls["activityPeriod"].buttons["月"].tap()
        XCTAssertTrue(app.staticTexts["月历热力图"].waitForExistence(timeout: 5))
        capture(app, "Footprints-Month")
        let first = app.buttons["activity-date-1"]
        reveal(first, in: app); first.tap()
        let date = app.staticTexts["selectedActivityDate"]
        reveal(date, in: app)
        XCTAssertTrue(date.label.contains("1日"))
        app.buttons["activityToday"].tap()
        app.swipeDown(); app.swipeDown(); app.swipeDown()
        let year = app.segmentedControls["activityPeriod"].buttons["年"]
        for _ in 0..<5 { if year.isHittable { break }; app.swipeDown() }
        year.tap()
        XCTAssertTrue(app.scrollViews["activityYearGrid"].waitForExistence(timeout: 5))
        capture(app, "Footprints-Year")
        app.segmentedControls.buttons["月度柱状图"].tap()
        XCTAssertTrue(app.otherElements["activityBars"].waitForExistence(timeout: 5))
        let all = app.buttons["activityAllRanks"]
        reveal(all, in: app); all.tap()
        XCTAssertTrue(app.buttons["activity-rank-5"].exists)
        let rank = app.buttons["activity-rank-0"]
        for _ in 0..<5 { if rank.isHittable { break }; app.swipeDown() }
        rank.tap()
        XCTAssertTrue(app.navigationBars["阅读记录"].waitForExistence(timeout: 5))
        app.buttons["activityResume"].tap()
        let guide = app.buttons["dismissGestureGuide"]
        XCTAssertTrue(guide.waitForExistence(timeout: 5)); guide.tap()
        XCTAssertTrue(app.staticTexts["chapterTitle"].waitForExistence(timeout: 5))
    }
    @MainActor func testFourPageCoverFillsScreenAndOpensRealReader() {
        let app = launch()
        let cover = app.otherElements["folioCover"]
        let navigation = app.folioNavigation
        XCTAssertEqual(navigation.buttons.allElementsBoundByIndex.map(\.label), ["封面", "书架", "书源", "设置"])
        let artwork = app.images["folioCoverArtwork"]
        XCTAssertTrue(artwork.exists)
        XCTAssertEqual(artwork.frame.minX, app.frame.minX, accuracy: 1)
        XCTAssertEqual(artwork.frame.minY, app.frame.minY, accuracy: 1)
        XCTAssertEqual(artwork.frame.width, app.frame.width, accuracy: 1)
        XCTAssertEqual(artwork.frame.height, app.frame.height, accuracy: 1)
        let chooser = app.buttons["folio-cover-select-stars"]
        XCTAssertTrue(chooser.isHittable, "Cover controls must remain above floating navigation: " + app.debugDescription)
        capture(app, "竹影-掀页-整屏封面")
        app.buttons["folioOpenBook"].tap()
        let guide = app.buttons["dismissGestureGuide"]
        if guide.waitForExistence(timeout: 3) { guide.tap() }
        XCTAssertTrue(app.staticTexts["chapterTitle"].waitForExistence(timeout: 5))
        XCTAssertEqual(app.buttons["readerClose"].label, "返回封面")
        app.buttons["readerClose"].tap()
        XCTAssertTrue(cover.waitForExistence(timeout: 5))
        navigation.buttons["书架"].tap()
        XCTAssertTrue(app.buttons["read-changfeng"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["folioOpenBook"].exists, "Inactive pages must leave the accessibility tree and cannot intercept presentations")
        capture(app, "竹影-掀页-书架")
        navigation.buttons["书源"].tap()
        XCTAssertTrue(app.buttons["sourceManage"].waitForExistence(timeout: 5))
        capture(app, "竹影-掀页-书源")
        app.buttons["folio-workspace-richDiscovery"].tap()
        XCTAssertTrue(app.buttons["discoverySourcePicker"].waitForExistence(timeout: 5))
        capture(app, "竹影-掀页-书源丰富模式")
        navigation.buttons["设置"].tap()
        XCTAssertTrue(app.buttons["profileReadingSettings"].waitForExistence(timeout: 5))
        reveal(app.buttons["allTools"], in: app)
        capture(app, "竹影-掀页-设置")
        let styles = app.buttons["profileTextStyles"]
        reveal(styles, in: app); styles.tap()
        XCTAssertTrue(app.buttons["folio-rich-highlight"].waitForExistence(timeout: 5))
        app.buttons["folio-rich-highlight"].tap()
        XCTAssertTrue(app.buttons["addReadingRule"].waitForExistence(timeout: 5))
    }
    @MainActor func testCoverSelectionAndLiftReadTheChosenBookWithoutChangingFavorites() {
        let app = launch()
        app.buttons["folio-cover-select-stars"].tap()
        XCTAssertEqual(app.staticTexts["folioCoverTitle"].label, "群星之外")
        app.otherElements["folioCover"].swipeUp()
        let guide = app.buttons["dismissGestureGuide"]
        if guide.waitForExistence(timeout: 3) { guide.tap() }
        XCTAssertTrue(app.staticTexts["chapterTitle"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["chapterTitle"].label.contains("第"))
        app.buttons["readerClose"].tap()
        XCTAssertEqual(app.staticTexts["folioCoverTitle"].label, "群星之外")
        app.openFolioShelf()
        XCTAssertTrue(app.buttons["shelf-filter-0"].label.contains("6"))
    }
    @MainActor func testEmptyProductionCoverDoesNotInventBooksAndCanOpenShelfAndSearch() {
        let app = launch(["--production"])
        XCTAssertTrue(app.staticTexts["故事，\n待你翻开。"].exists)
        XCTAssertFalse(app.buttons["folio-cover-select-changfeng"].exists)
        XCTAssertFalse(app.staticTexts["folioCoverChapter"].exists)
        app.buttons["folioOpenBook"].tap()
        XCTAssertTrue(app.staticTexts["这里还没有故事"].waitForExistence(timeout: 5))
        app.folioNavigation.buttons["封面"].tap()
        app.buttons["folioEmptySearch"].tap()
        XCTAssertTrue(app.searchFields.firstMatch.waitForExistence(timeout: 5))
    }
    @MainActor func testVisitedPagesKeepSearchQueryStatisticsAndRichSourceWorkspace() {
        let app = launch()
        app.openFolioUtility("footprints")
        app.segmentedControls["activityPeriod"].buttons["周"].tap()
        app.openFolioUtility("search")
        let search = app.searchFields.firstMatch
        XCTAssertTrue(search.waitForExistence(timeout: 5)); search.tap(); search.typeText("星\n")
        XCTAssertTrue(app.buttons["result-stars"].waitForExistence(timeout: 5))
        app.openFolioUtility("footprints")
        XCTAssertTrue(app.segmentedControls["activityPeriod"].buttons["周"].isSelected)
        app.folioNavigation.buttons["书源"].tap()
        app.buttons["folio-workspace-richDiscovery"].tap()
        app.folioNavigation.buttons["设置"].tap()
        app.folioNavigation.buttons["书源"].tap()
        XCTAssertTrue(app.buttons["discoverySourcePicker"].exists)
        app.openFolioUtility("search")
        XCTAssertEqual(search.value as? String, "星")
        XCTAssertTrue(app.buttons["result-stars"].exists)
    }
    @MainActor func testShortcutLimitOrderingPersistenceAndAllDestinationsRemainReachable() {
        let app = launch(); settings(app)
        toggle(app.switches["nav-toggle-footprints"], in: app)
        toggle(app.switches["nav-toggle-discover"], in: app)
        toggle(app.switches["nav-toggle-sources"], in: app)
        XCTAssertFalse(app.switches["nav-toggle-tools"].isEnabled)
        let move = app.buttons["nav-move-sources-up"]
        reveal(move, in: app); move.tap()
        toggle(app.switches["navAutoCollapse"], in: app)
        app.terminate()
        app.launchArguments = ["--ui-testing", "--preserve-ui-test-state"]; app.launch()
        XCTAssertTrue(app.buttons["folioMore"].waitForExistence(timeout: 10))
        app.buttons["folioMore"].tap()
        let entries = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'folio-shortcut-'"))
            .allElementsBoundByIndex.sorted { $0.frame.minY < $1.frame.minY }
        XCTAssertEqual(Array(entries.prefix(2).map(\.label)), ["书源", "发现"])
        XCTAssertTrue(app.buttons["folio-shortcut-footprints"].exists)
        XCTAssertTrue(app.buttons["folio-shortcut-search"].exists)
        XCTAssertTrue(app.buttons["folio-shortcut-tools"].exists)
        app.buttons["folio-shortcut-sources"].tap()
        XCTAssertTrue(app.buttons["sourceManage"].waitForExistence(timeout: 5))
        XCTAssertEqual(app.folioNavigation.buttons.count, 4)
        settings(app)
        XCTAssertEqual(app.switches["navAutoCollapse"].value as? String, "1")
        let reset = app.buttons["resetNavigation"]
        reveal(reset, in: app); reset.tap()
        XCTAssertEqual(app.switches["navAutoCollapse"].value as? String, "0")
        app.openFolioUtility("tools")
        XCTAssertTrue(app.buttons["toolsEditShortcuts"].waitForExistence(timeout: 5))
    }
    @MainActor func testAutomaticCollapseKeepsMoreAndFixedModeStaysExpanded() {
        let app = launch(); settings(app)
        toggle(app.switches["navAutoCollapse"], in: app)
        app.openFolioShelf(); app.swipeUp()
        let source = app.folioNavigation.buttons["书源"]
        let collapsed = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == false"), object: source)
        XCTAssertEqual(XCTWaiter.wait(for: [collapsed], timeout: 5), .completed)
        XCTAssertTrue(app.buttons["folioMore"].isHittable)
        app.folioNavigation.buttons["书架"].tap()
        XCTAssertTrue(source.isHittable)
        app.swipeUp(); app.swipeDown()
        let expanded = XCTNSPredicateExpectation(predicate: NSPredicate(format: "hittable == true"), object: source)
        XCTAssertEqual(XCTWaiter.wait(for: [expanded], timeout: 5), .completed)
        settings(app)
        toggle(app.switches["navAutoCollapse"], in: app)
        app.openFolioShelf(); app.swipeUp()
        XCTAssertTrue(source.isHittable)
        XCTAssertTrue(app.buttons["folioMore"].isHittable)
    }
    @MainActor func testBottomSwipeTurnsPagesButSourceRowSwipeDoesNot() {
        let app = launch()
        app.folioNavigation.swipeLeft()
        XCTAssertTrue(app.buttons["shelfTitle"].exists || app.staticTexts["shelfTitle"].exists)
        app.folioNavigation.swipeLeft()
        XCTAssertTrue(app.buttons["sourceManage"].waitForExistence(timeout: 5))
        app.folioNavigation.swipeRight()
        XCTAssertTrue(app.folioNavigation.buttons["书架"].isSelected)
        app.folioNavigation.swipeLeft()
        XCTAssertTrue(app.folioNavigation.buttons["书源"].isSelected)
        let row = app.buttons["source-row-shanhai"]
        XCTAssertTrue(row.exists)
        row.swipeLeft()
        XCTAssertTrue(app.buttons["source-edit-shanhai"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.folioNavigation.buttons["书源"].isSelected)
        capture(app, "竹影-掀页-书源行手势保留")
    }
    @MainActor func testScrolledWorkspaceAndSettingsKeepLastActionsAboveGlassNavigation() {
        let app = launch()
        app.folioNavigation.buttons["设置"].tap()
        let styles = app.buttons["profileTextStyles"]
        reveal(styles, in: app); styles.tap()
        for _ in 0..<4 { app.swipeUp() }
        let purify = app.buttons["folio-rich-purify"]
        XCTAssertTrue(purify.isHittable)
        XCTAssertLessThanOrEqual(purify.frame.maxY, app.folioNavigation.frame.minY)
        capture(app, "竹影-正文与样式-底部边界")
        app.navigationBars.buttons.element(boundBy: 0).tap()
        app.folioNavigation.buttons["设置"].tap()
        for _ in 0..<4 { app.swipeUp() }
        let history = app.buttons["readingHistory"]
        XCTAssertTrue(history.isHittable)
        XCTAssertLessThanOrEqual(history.frame.maxY, app.folioNavigation.frame.minY)
        capture(app, "竹影-掀页-设置底部边界")
        history.tap()
        XCTAssertTrue(app.navigationBars["阅读历史"].waitForExistence(timeout: 5))
    }
    @MainActor func testLandscapeCoverKeepsOpenAndChooserAboveGlassNavigation() {
        let app = launch()
        XCUIDevice.shared.orientation = .landscapeLeft
        defer { XCUIDevice.shared.orientation = .portrait }
        let settled = expectation(for: NSPredicate { _, _ in
            app.frame.width > app.frame.height
        }, evaluatedWith: app)
        wait(for: [settled], timeout: 5)
        let open = app.buttons["folioOpenBook"]
        XCTAssertTrue(open.exists)
        XCTAssertGreaterThanOrEqual(open.frame.height, 44)
        XCTAssertLessThanOrEqual(open.frame.maxY, app.folioNavigation.frame.minY)
        let chooser = app.buttons["folio-cover-select-stars"]
        XCTAssertTrue(chooser.exists)
        XCTAssertGreaterThanOrEqual(chooser.frame.height, 44)
        XCTAssertGreaterThanOrEqual(chooser.frame.minX, app.frame.minX)
        XCTAssertLessThanOrEqual(chooser.frame.maxX, app.frame.maxX)
        XCTAssertGreaterThanOrEqual(chooser.frame.minY, app.frame.minY)
        XCTAssertLessThanOrEqual(chooser.frame.maxY, app.folioNavigation.frame.minY)
        // During rotation UIKit can report an invalid AX activation point.
        // Exercise the visible 44-point control and verify its real action.
        chooser.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        XCTAssertEqual(app.staticTexts["folioCoverTitle"].label, "群星之外")
        open.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        let guide = app.buttons["dismissGestureGuide"]
        if guide.waitForExistence(timeout: 3) { guide.tap() }
        XCTAssertTrue(app.staticTexts["chapterTitle"].waitForExistence(timeout: 5))
        app.buttons["readerClose"].tap()
        XCTAssertTrue(app.buttons["folioOpenBook"].waitForExistence(timeout: 5))
        let first = app.buttons["folio-cover-select-changfeng"]
        XCTAssertTrue(first.isHittable)
        first.tap()
        XCTAssertEqual(app.staticTexts["folioCoverTitle"].label, "长风渡山海")
        let screenshot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        screenshot.name = "竹影-掀页-横屏封面"; screenshot.lifetime = .keepAlways; add(screenshot)
    }
}

@MainActor extension XCUIApplication {
    /// Wait for each Files navigation step. Its file provider can publish the
    /// parent folder before the selected folder's contents finish loading.
    func revealFixtureFile(_ file: XCUIElement) {
        let folder = collectionViews["File View"].cells.matching(
            NSPredicate(format: "identifier IN %@", ["竹影, Container", "Zhuying, Container"])
        ).firstMatch
        if file.waitForExistence(timeout: 3) { return }
        if folder.exists && folder.isHittable {
            tapFilePickerItem(folder)
            _ = file.waitForExistence(timeout: 12)
            return
        }
        for _ in 0..<2 {
            let browse = buttons.matching(NSPredicate(format: "label IN %@", ["Browse", "浏览"]))
                .allElementsBoundByIndex.first { $0.isHittable }
            browse?.tap()
        }
        let location = cells.matching(
                NSPredicate(format: "label IN %@", ["On My iPhone", "我的iPhone", "我的 iPhone"])
            ).firstMatch
        if location.waitForExistence(timeout: 5) { location.tap() }
        if folder.waitForExistence(timeout: 5) {
            tapFilePickerItem(folder)
        }
        _ = file.waitForExistence(timeout: 12)
    }

    func tapFilePickerItem(_ item: XCUIElement) {
        // iOS Files includes metadata beneath the icon in its cell frame.
        // The cell midpoint can land on a non-opening label/empty region.
        let icon = item.images.firstMatch
        let target = icon.exists && icon.isHittable ? icon : item
        target.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
    }

    var folioNavigation: XCUIElement { otherElements["folioNavigation"] }
    func openFolioShelf() {
        let shelf = folioNavigation.buttons["书架"]
        XCTAssertTrue(shelf.waitForExistence(timeout: 10), debugDescription)
        shelf.tap()
        if folioNavigation.buttons.count == 1 { shelf.tap() }
    }
    func openFolioShelfUnlessStorageAlert() {
        if launchArguments.contains("--storage-retry-fixture") { return }
        openFolioShelf()
    }
    func openFolioUtility(_ id: String) {
        let more = buttons["folioMore"]
        XCTAssertTrue(more.waitForExistence(timeout: 10), debugDescription); more.tap()
        let item = buttons["folio-shortcut-" + id]
        XCTAssertTrue(item.waitForExistence(timeout: 5), debugDescription); item.tap()
    }
    func openReadingSpace() {
        folioNavigation.buttons["设置"].tap()
        if navigationBars["阅读空间"].exists { return }
        let entry = buttons["profileReadingSpace"]
        for _ in 0..<10 { if entry.isHittable { break }; swipeUp() }
        XCTAssertTrue(entry.isHittable, debugDescription); entry.tap()
        XCTAssertTrue(navigationBars["阅读空间"].waitForExistence(timeout: 5))
    }
}

import XCTest

final class SakuRapiUITests: XCTestCase {
    let app = XCUIApplication()

    override func setUpWithError() throws {
        continueAfterFailure = false
        app.launchArguments = ["-UITesting", "YES"]
        app.launch()
    }

    func testTabNavigation() throws {
        let tabBar = app.tabBars.firstMatch

        let expensesTab = tabBar.buttons["Pengeluaran"]
        let statisticsTab = tabBar.buttons["Statistik"]
        let scanTab = tabBar.buttons["Scan Struk"]
        let settingsTab = tabBar.buttons["Pengaturan"]

        XCTAssertTrue(expensesTab.waitForExistence(timeout: 5))
        XCTAssertTrue(statisticsTab.exists)
        XCTAssertTrue(scanTab.exists)
        XCTAssertTrue(settingsTab.exists)

        statisticsTab.tap()
        XCTAssertTrue(app.navigationBars["Statistik"].waitForExistence(timeout: 2))

        scanTab.tap()
        XCTAssertTrue(app.navigationBars["Scan Struk"].waitForExistence(timeout: 2))

        settingsTab.tap()
        XCTAssertTrue(app.navigationBars["Pengaturan"].waitForExistence(timeout: 2))

        expensesTab.tap()
        XCTAssertTrue(app.navigationBars["Pengeluaran"].waitForExistence(timeout: 2))
    }

    func testAddExpense() throws {
        let addButton = app.navigationBars.buttons["plus"]
        XCTAssertTrue(addButton.waitForExistence(timeout: 5))
        addButton.tap()

        XCTAssertTrue(app.navigationBars["Tambah Pengeluaran"].waitForExistence(timeout: 2))

        let amountField = app.textFields.firstMatch
        amountField.tap()
        amountField.typeText("50000")

        let categoryButton = app.buttons["Kategori"]
        categoryButton.tap()

        let makananOption = app.buttons["Makanan"]
        XCTAssertTrue(makananOption.waitForExistence(timeout: 2))
        makananOption.tap()

        let noteField = app.textFields["Tambah catatan..."]
        noteField.tap()
        noteField.typeText("Makan siang")

        let saveButton = app.buttons["Tambah"]
        XCTAssertTrue(saveButton.isEnabled)
        saveButton.tap()

        XCTAssertTrue(app.navigationBars["Pengeluaran"].waitForExistence(timeout: 2))

        let expenseRow = app.staticTexts["Makan siang"]
        XCTAssertTrue(expenseRow.waitForExistence(timeout: 2))
    }

    func testAddExpenseValidation() throws {
        let addButton = app.navigationBars.buttons["plus"]
        addButton.tap()

        let saveButton = app.buttons["Tambah"]
        XCTAssertFalse(saveButton.isEnabled)

        let amountField = app.textFields.firstMatch
        amountField.tap()
        amountField.typeText("0")

        XCTAssertFalse(saveButton.isEnabled)

        amountField.clearText()
        amountField.typeText("25000")

        XCTAssertTrue(saveButton.isEnabled)
    }

    func testCategoryFilter() throws {
        let filterButton = app.buttons["Filter"]
        XCTAssertTrue(filterButton.waitForExistence(timeout: 5))
        filterButton.tap()

        let todayOption = app.buttons["Hari Ini"]
        XCTAssertTrue(todayOption.waitForExistence(timeout: 2))
        todayOption.tap()

        let weekOption = app.buttons["Minggu Ini"]
        weekOption.tap()

        let monthOption = app.buttons["Bulan Ini"]
        monthOption.tap()

        let allOption = app.buttons["Semua"]
        allOption.tap()
    }

    func testSearchExpense() throws {
        let searchField = app.searchFields["Cari catatan..."]
        XCTAssertTrue(searchField.waitForExistence(timeout: 5))
        searchField.tap()
        searchField.typeText("makan")

        let cancelButton = app.buttons["Cancel"]
        cancelButton.tap()
    }

    func testSwipeToDelete() throws {
        let addButton = app.navigationBars.buttons["plus"]
        addButton.tap()

        let amountField = app.textFields.firstMatch
        amountField.tap()
        amountField.typeText("10000")

        let categoryButton = app.buttons["Kategori"]
        categoryButton.tap()
        app.buttons["Transport"].tap()

        let saveButton = app.buttons["Tambah"]
        saveButton.tap()

        let expenseCell = app.cells.containing(.staticText, identifier: "Transport").firstMatch
        expenseCell.swipeLeft()

        let deleteButton = app.buttons["Hapus"]
        XCTAssertTrue(deleteButton.waitForExistence(timeout: 2))
        deleteButton.tap()

        XCTAssertFalse(expenseCell.waitForExistence(timeout: 2))
    }

    func testStatisticsView() throws {
        let tabBar = app.tabBars.firstMatch
        tabBar.buttons["Statistik"].tap()

        XCTAssertTrue(app.navigationBars["Statistik"].waitForExistence(timeout: 2))

        let weekSegment = app.buttons["Minggu Ini"]
        let monthSegment = app.buttons["Bulan Ini"]
        let yearSegment = app.buttons["Tahun Ini"]

        XCTAssertTrue(weekSegment.exists)
        XCTAssertTrue(monthSegment.exists)
        XCTAssertTrue(yearSegment.exists)

        weekSegment.tap()
        monthSegment.tap()
        yearSegment.tap()
    }

    func testScanReceiptView() throws {
        let tabBar = app.tabBars.firstMatch
        tabBar.buttons["Scan Struk"].tap()

        XCTAssertTrue(app.navigationBars["Scan Struk"].waitForExistence(timeout: 2))

        let cameraButton = app.buttons["Ambil Foto Struk"]
        let galleryButton = app.buttons["Pilih dari Galeri"]

        XCTAssertTrue(cameraButton.exists)
        XCTAssertTrue(galleryButton.exists)
    }

    func testSettingsView() throws {
        let tabBar = app.tabBars.firstMatch
        tabBar.buttons["Pengaturan"].tap()

        XCTAssertTrue(app.navigationBars["Pengaturan"].waitForExistence(timeout: 2))

        let currencyPicker = app.pickers["Mata Uang"]
        XCTAssertTrue(currencyPicker.exists)

        let defaultCategoryPicker = app.pickers["Kategori Default"]
        XCTAssertTrue(defaultCategoryPicker.exists)

        let weekToggle = app.switches["Minggu Dimulai Senin"]
        XCTAssertTrue(weekToggle.exists)
    }

    func testSettingsBudget() throws {
        let tabBar = app.tabBars.firstMatch
        tabBar.buttons["Pengaturan"].tap()

        let addBudgetButton = app.buttons["Tambah Anggaran"]
        XCTAssertTrue(addBudgetButton.waitForExistence(timeout: 2))
        addBudgetButton.tap()

        XCTAssertTrue(app.navigationBars["Tambah Anggaran"].waitForExistence(timeout: 2))

        let amountField = app.textFields.firstMatch
        amountField.tap()
        amountField.typeText("1000000")

        let categoryPicker = app.buttons["Makanan"]
        categoryPicker.tap()
        app.buttons["Belanja"].tap()

        let saveButton = app.buttons["Tambah"]
        saveButton.tap()

        XCTAssertTrue(app.navigationBars["Pengaturan"].waitForExistence(timeout: 2))
    }

    func testExportData() throws {
        let tabBar = app.tabBars.firstMatch
        tabBar.buttons["Pengaturan"].tap()

        let exportButton = app.buttons["Ekspor Data (CSV)"]
        XCTAssertTrue(exportButton.waitForExistence(timeout: 2))
        exportButton.tap()

        // Share sheet appears - just verify it doesn't crash
        sleep(1)
    }

    func testHelpView() throws {
        let tabBar = app.tabBars.firstMatch
        tabBar.buttons["Pengaturan"].tap()

        let helpLink = app.staticTexts["Bantuan & Dukungan"]
        XCTAssertTrue(helpLink.waitForExistence(timeout: 2))
        helpLink.tap()

        XCTAssertTrue(app.navigationBars["Bantuan"].waitForExistence(timeout: 2))

        let sections = ["Cara Penggunaan", "Widget", "Tips"]
        for section in sections {
            XCTAssertTrue(app.staticTexts[section].exists)
        }
    }
}

extension XCUIElement {
    func clearText() {
        guard let stringValue = self.value as? String else { return }
        let deleteString = String(repeating: XCUIKeyboardKey.delete.rawValue, count: stringValue.count)
        self.typeText(deleteString)
    }
}
// Unit tests will go here

import XCTest
@testable import MentiMail

final class MentiMailTests: XCTestCase {
    
    func testEmailPriorityMatrix() {
        let email = EmailMessage(
            accountId: UUID(),
            subject: "SÜRGŐS: Projekt határidő ma",
            sender: EmailAddress(name: "Boss", address: "boss@company.com"),
            recipients: [EmailAddress(address: "me@company.com")],
            body: "Fontos feladat azonnal",
            date: Date()
        )
        
        let priority = PriorityMatrix.suggestPriority(for: email)
        XCTAssertEqual(priority, .azonnali)
    }
    
    func testSmartFolderMatching() {
        let folder = SmartFolder(
            name: "Test Folder",
            rules: [
                FilterRule(field: .subject, condition: .contains, value: "test")
            ]
        )
        
        let matchingEmail = EmailMessage(
            accountId: UUID(),
            subject: "This is a test email",
            sender: EmailAddress(address: "test@test.com"),
            recipients: [],
            body: "Test body",
            date: Date()
        )
        
        let nonMatchingEmail = EmailMessage(
            accountId: UUID(),
            subject: "No match here",
            sender: EmailAddress(address: "test@test.com"),
            recipients: [],
            body: "Body",
            date: Date()
        )
        
        XCTAssertTrue(folder.matches(email: matchingEmail))
        XCTAssertFalse(folder.matches(email: nonMatchingEmail))
    }
    
    func testEmailValidation() {
        XCTAssertTrue("test@example.com".isValidEmail)
        XCTAssertFalse("invalid-email".isValidEmail)
        XCTAssertFalse("@example.com".isValidEmail)
    }
}

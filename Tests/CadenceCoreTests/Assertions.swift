import Foundation

var assertionCount = 0
func check(_ condition: Bool, _ message: String, file: String, line: Int) {
    assertionCount += 1
    if !condition { fputs("FAIL \(file):\(line): \(message)\n", stderr); exit(1) }
}
func expectEqual<T: Equatable>(_ a: @autoclosure () throws -> T, _ b: @autoclosure () throws -> T, file: String = #filePath, line: Int = #line) {
    do { let lhs = try a(); let rhs = try b(); check(lhs == rhs, "\(lhs) != \(rhs)", file: file, line: line) }
    catch { check(false, "Unexpected error: \(error)", file: file, line: line) }
}
func expectTrue(_ value: @autoclosure () -> Bool, file: String = #filePath, line: Int = #line) { check(value(), "Expected true", file: file, line: line) }
func expectFalse(_ value: @autoclosure () -> Bool, file: String = #filePath, line: Int = #line) { check(!value(), "Expected false", file: file, line: line) }
func expectNil<T>(_ value: @autoclosure () -> T?, file: String = #filePath, line: Int = #line) { check(value() == nil, "Expected nil", file: file, line: line) }
func expectNotNil<T>(_ value: @autoclosure () -> T?, file: String = #filePath, line: Int = #line) { check(value() != nil, "Expected non-nil", file: file, line: line) }
func expectLessOrEqual<T: Comparable>(_ lhs: T, _ rhs: T, file: String = #filePath, line: Int = #line) { check(lhs <= rhs, "Expected \(lhs) <= \(rhs)", file: file, line: line) }
func expectThrows<T>(_ value: @autoclosure () throws -> T, file: String = #filePath, line: Int = #line) {
    do { _ = try value(); check(false, "Expected error", file: file, line: line) } catch { assertionCount += 1 }
}

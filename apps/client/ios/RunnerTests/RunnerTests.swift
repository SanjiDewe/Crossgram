import Darwin
import XCTest

final class RunnerTests: XCTestCase {
  func testCrossgramHostLoadsTDLibSymbols() throws {
    guard let process = dlopen(nil, RTLD_NOW) else {
      throw XCTSkip("The Runner test host could not be opened by dyld")
    }
    defer { dlclose(process) }

    for symbol in ["td_create_client_id", "td_send", "td_receive", "td_execute"] {
      let address = symbol.withCString { dlsym(process, $0) }
      XCTAssertNotNil(address, "TDLib symbol is not available in the Runner test host: \(symbol)")
    }
  }
}

// Isis prototype entry point (the regimen app).
import Foundation
let args = CommandLine.arguments
if args.count > 1 && args[1] == "--version" {
    print("Isis 0.1.0-proto")
} else {
    print("Isis: prototype ready")
}

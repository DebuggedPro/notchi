import SwiftUI

@main
struct PortalApp: App {
    @StateObject private var phone = PhoneModel()

    var body: some Scene {
        WindowGroup {
            PortalHome(phone: phone)
                .onAppear { phone.start() }
                .onOpenURL { url in phone.ingest(raw: url.absoluteString) }
        }
    }
}

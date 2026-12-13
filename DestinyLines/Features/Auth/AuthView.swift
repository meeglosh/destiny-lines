import SwiftUI

/// Sign in / sign up, ported from `app/auth.tsx`: centred form on the diagonal wash,
/// email and password fields in card-coloured wells with a lime hairline, a primary
/// action, and a link that toggles between the two modes.
struct AuthView: View {
    @Environment(AppState.self) private var appState
    @Environment(ReadingStore.self) private var readingStore
    @Environment(StoreManager.self) private var store

    @State private var email = ""
    @State private var password = ""
    @State private var isSignUp = false
    @State private var isBusy = false
    @State private var errorMessage: String?

    @FocusState private var focused: Field?
    private enum Field { case email, password }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                Wordmark()
                    .padding(.bottom, 48)

                PageHeader(title: isSignUp ? "Create an account" : "Sign in",
                           detail: isSignUp
                           ? "Your readings are saved to your account so you can come back to them."
                           : "Sign in to see your saved readings and your Destiny Pass.")
                    .padding(.bottom, 32)

                VStack(alignment: .leading, spacing: 20) {
                    field(label: "Email", placeholder: "your@email.com", text: $email, field: .email)
                    field(label: "Password", placeholder: "••••••••", text: $password, field: .password, secure: true)

                    if let errorMessage {
                        Text(errorMessage)
                            .font(Typography.secondary)
                            .foregroundStyle(Theme.error)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    PrimaryButton(title: isSignUp ? "Sign up" : "Sign in", isBusy: isBusy) {
                        Task { await submit() }
                    }
                    .padding(.top, 12)

                    LinkButton(title: isSignUp
                               ? "Already have an account? Sign in"
                               : "Don't have an account? Sign up") {
                        isSignUp.toggle()
                        errorMessage = nil
                    }
                    .frame(maxWidth: .infinity)
                    .disabled(isBusy)
                }

                Spacer(minLength: 40)
            }
            .padding(.horizontal, Theme.screenPadding)
            .padding(.top, 8)
        }
        .scrollDismissesKeyboard(.interactively)
        .appBackground()
    }

    private func field(
        label: String,
        placeholder: String,
        text: Binding<String>,
        field: Field,
        secure: Bool = false
    ) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(label)
                .font(Typography.label)
                .foregroundStyle(Theme.text)

            Group {
                if secure {
                    SecureField("Password", text: text, prompt: promptText(placeholder))
                        .textContentType(isSignUp ? .newPassword : .password)
                } else {
                    TextField("Email", text: text, prompt: promptText(placeholder))
                        .keyboardType(.emailAddress)
                        .textContentType(.emailAddress)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                }
            }
            .font(Typography.body)
            .foregroundStyle(Theme.text)
            .focused($focused, equals: field)
            .accessibilityIdentifier(field == .email ? "authEmail" : "authPassword")
            .padding(.horizontal, 16)
            .frame(minHeight: 52)
            .background(RoundedRectangle(cornerRadius: Theme.buttonRadius).fill(Theme.card))
            .overlay(
                RoundedRectangle(cornerRadius: Theme.buttonRadius)
                    .strokeBorder(focused == field ? Theme.primary.opacity(0.6) : Theme.hairlineStrong, lineWidth: 1)
            )
            .disabled(isBusy)
        }
    }

    private func promptText(_ placeholder: String) -> Text {
        Text(placeholder).foregroundStyle(Theme.textSecondary)
    }

    private func submit() async {
        email = email.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !email.isEmpty, !password.isEmpty else {
            errorMessage = "Please enter email and password"
            return
        }
        isBusy = true
        errorMessage = nil
        defer { isBusy = false }

        do {
            if isSignUp {
                try await APIClient.shared.signUp(email: email, password: password)
            } else {
                try await APIClient.shared.signIn(email: email, password: password)
            }
            readingStore.removeAll()
            appState.enterApp()
            await store.refreshEntitlement()
        } catch let error as APIError {
            errorMessage = error.userMessage
        } catch {
            errorMessage = "Something went wrong. Check your connection and try again."
        }
    }
}

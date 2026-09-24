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
            VStack(spacing: 0) {
                CelestialHeader(subtitle: "Your story awaits")
                    .padding(.bottom, 32)
                Image("CelestialMark").resizable().scaledToFit().frame(width: 84, height: 84).padding(.bottom, 24)

                Text(isSignUp ? "Create Account" : "Welcome Back")
                    .font(Typography.title)
                    .foregroundStyle(Theme.text)
                    .multilineTextAlignment(.center)
                    .padding(.bottom, 8)

                Text(isSignUp
                     ? "Sign up to start your palm reading journey"
                     : "Sign in to continue your journey")
                    .font(Typography.secondary)
                    .foregroundStyle(Theme.textSecondary)
                    .multilineTextAlignment(.center)
                    .padding(.bottom, 40)

                VStack(spacing: 20) {
                    field(label: "Email", placeholder: "your@email.com", text: $email, field: .email)
                    field(label: "Password", placeholder: "••••••••", text: $password, field: .password, secure: true)

                    if let errorMessage {
                        Text(errorMessage)
                            .font(Typography.secondary)
                            .foregroundStyle(Theme.error)
                            .multilineTextAlignment(.center)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    PrimaryButton(title: isSignUp ? "Sign Up" : "Sign In", isBusy: isBusy) {
                        Task { await submit() }
                    }
                    .padding(.top, 20)

                    LinkButton(title: isSignUp
                               ? "Already have an account? Sign In"
                               : "Don't have an account? Sign Up") {
                        isSignUp.toggle()
                        errorMessage = nil
                    }
                    .frame(maxWidth: .infinity)
                    .disabled(isBusy)
                }

                Spacer(minLength: 40)
            }
            .padding(.horizontal, Theme.screenPadding)
        }
        .scrollDismissesKeyboard(.interactively)
        .appBackground(gradient: true)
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
            .padding(16)
            .background(RoundedRectangle(cornerRadius: Theme.buttonRadius).fill(Theme.card))
            .overlay(
                RoundedRectangle(cornerRadius: Theme.buttonRadius)
                    .strokeBorder(Theme.hairline, lineWidth: 1)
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

import SwiftUI

struct LoginView: View {
    @Bindable var viewModel: LoginViewModel
    @State private var isPasswordVisible = false

    private var strings: LoginStrings { viewModel.strings }

    var body: some View {
        ZStack {
            Color(uiColor: .systemGroupedBackground)
                .ignoresSafeArea()

            ScrollView {
                VStack(spacing: 28) {
                    header
                    loginForm
                    languageSelector
                    Text(strings.footer)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.top, 8)
                }
                .frame(maxWidth: 440)
                .padding(.horizontal, 28)
                .padding(.vertical, 44)
                .frame(maxWidth: .infinity)
            }
        }
        .preferredColorScheme(.light)
    }

    private var header: some View {
        VStack(spacing: 14) {
            Image(systemName: "calendar.day.timeline.left")
                .font(.system(size: 38, weight: .medium))
                .foregroundStyle(.white)
                .frame(width: 76, height: 76)
                .background(
                    LinearGradient(
                        colors: [.blue, .indigo],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    in: RoundedRectangle(cornerRadius: 22, style: .continuous)
                )

            Text("慢慢计划")
                .font(.largeTitle.weight(.bold))
                .foregroundStyle(.primary)

            Text("Daily Weekly Planner")
                .font(.subheadline)
                .foregroundStyle(.secondary)

            Text(strings.welcome)
                .font(.title2.weight(.semibold))
                .padding(.top, 12)

            Text(strings.description)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
    }

    private var loginForm: some View {
        VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 8) {
                Text(strings.username)
                    .font(.subheadline.weight(.medium))

                TextField(strings.usernamePlaceholder, text: $viewModel.username)
                    .textContentType(.username)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .submitLabel(.next)
                    .padding(15)
                    .background(.background, in: RoundedRectangle(cornerRadius: 12))
                    .overlay {
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(Color.secondary.opacity(0.2), lineWidth: 1)
                    }
                    .onChange(of: viewModel.username) {
                        viewModel.clearMessage()
                    }
            }

            VStack(alignment: .leading, spacing: 8) {
                Text(strings.password)
                    .font(.subheadline.weight(.medium))

                HStack(spacing: 10) {
                    Group {
                        if isPasswordVisible {
                            TextField(strings.passwordPlaceholder, text: $viewModel.password)
                        } else {
                            SecureField(strings.passwordPlaceholder, text: $viewModel.password)
                        }
                    }
                    .textContentType(.password)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .submitLabel(.go)
                    .onSubmit {
                        Task { await viewModel.signIn() }
                    }

                    Button {
                        isPasswordVisible.toggle()
                    } label: {
                        Image(systemName: isPasswordVisible ? "eye.slash" : "eye")
                            .foregroundStyle(.secondary)
                    }
                    .accessibilityLabel(isPasswordVisible ? "Hide password" : "Show password")
                }
                .padding(15)
                .background(.background, in: RoundedRectangle(cornerRadius: 12))
                .overlay {
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(Color.secondary.opacity(0.2), lineWidth: 1)
                }
                .onChange(of: viewModel.password) {
                    viewModel.clearMessage()
                }
            }

            if let message = viewModel.message {
                Text(strings.message(for: message))
                    .font(.footnote)
                    .foregroundStyle(.red)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("loginErrorMessage")
            }

            Button {
                Task { await viewModel.signIn() }
            } label: {
                HStack(spacing: 10) {
                    if viewModel.isLoading {
                        ProgressView()
                            .tint(.white)
                    }
                    Text(viewModel.isLoading ? "…" : strings.signIn)
                        .font(.headline)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .foregroundStyle(.white)
                .background(Color.accentColor, in: RoundedRectangle(cornerRadius: 14))
            }
            .disabled(viewModel.isLoading)
            .accessibilityIdentifier("loginButton")
        }
        .padding(22)
        .background(.background, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private var languageSelector: some View {
        VStack(spacing: 10) {
            Text(strings.language)
                .font(.footnote.weight(.medium))
                .foregroundStyle(.secondary)

            Picker(strings.language, selection: $viewModel.language) {
                ForEach(AppLanguage.allCases) { language in
                    Text(language.displayName).tag(language)
                }
            }
            .pickerStyle(.segmented)
            .accessibilityIdentifier("loginLanguagePicker")
        }
    }
}

/// Hook for "Continue with Google". Keep `false` until the app has a native
/// Google flow: the API only supports the browser OAuth redirect (plan §7 B2:
/// Better Auth `idToken` sign-in for the app's iOS / Android client ids).
///
/// When it becomes `true`, the login screen shows the canvas "Continue with
/// Google" button whenever `GET /api/security/public` reports Google enabled.
// TODO(B2): native Google sign-in, then flip this to true.
const kGoogleSignInAvailable = false;

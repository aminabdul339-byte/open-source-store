/// `retry:` for providers whose failure the screen shows with its own
/// "Try again" (Riverpod 3 would otherwise retry silently with backoff and
/// keep the screen in a loading state).
Duration? noRetry(int retryCount, Object error) => null;

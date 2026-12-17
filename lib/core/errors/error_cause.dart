import 'package:flutter_riverpod/misc.dart' show ProviderException;

/// Whether [error] is a [T], directly or inside the [ProviderException]
/// that Riverpod 3 throws when a watched or read provider has failed.
bool causedBy<T>(Object error) =>
    error is T || (error is ProviderException && causedBy<T>(error.exception));

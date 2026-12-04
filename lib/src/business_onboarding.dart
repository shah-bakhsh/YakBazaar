/// Loads an account's existing shop before attempting to create one.
/// If two requests race, a unique-owner conflict is resolved by reloading
/// the existing shop instead of replacing or duplicating it.
Future<T> openOrCreateShop<T>({
  required Future<T?> Function() findExisting,
  required Future<T> Function() createNew,
  required bool Function(Object error) isDuplicate,
}) async {
  final existing = await findExisting();
  if (existing != null) return existing;

  try {
    return await createNew();
  } catch (error) {
    if (!isDuplicate(error)) rethrow;
    final recovered = await findExisting();
    if (recovered != null) return recovered;
    rethrow;
  }
}

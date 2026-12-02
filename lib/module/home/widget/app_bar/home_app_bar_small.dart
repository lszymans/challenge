part of '../../home_page.dart';

class _HomeAppBarSmall extends StatelessWidget implements PreferredSizeWidget {
  const _HomeAppBarSmall();

  @override
  Widget build(BuildContext context) {
    return AppBar(
      automaticallyImplyLeading: false,
      centerTitle: true,
      actions: [
        IconButton(
          icon: const Icon(Icons.more_vert),
          onPressed: () => _openMenu(context),
        ),
        const SizedBox.square(dimension: AppDimens.spaceM),
      ],
    );
  }

  void _openMenu(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => const _OverflowMenuSheet(),
    );
  }

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);
}

class _OverflowMenuSheet extends StatelessWidget {
  const _OverflowMenuSheet();

  @override
  Widget build(BuildContext context) {
    return ListView(
      shrinkWrap: true,
      children: [
        ListTile(
          leading: const Icon(Icons.language),
          title: Text(context.tr(LocaleKeys.language)),
          onTap: () {
            context.pop();
            showModalBottomSheet<void>(
              context: context,
              useSafeArea: true,
              builder: (_) => const LanguageSelectorSheet(),
            );
          },
        ),
        ListTile(
          leading: const Icon(Icons.person),
          title: Text(context.tr(LocaleKeys.account)),
          onTap: () {
            context.pop();
            showModalBottomSheet<void>(
              context: context,
              useSafeArea: true,
              builder: (_) => const AccountMenuSheet(),
            );
          },
        ),
        const SizedBox(height: AppDimens.spaceM),
      ],
    );
  }
}

class LanguageSelectorSheet extends StatelessWidget {
  const LanguageSelectorSheet({super.key});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _SheetHeader(title: context.tr(LocaleKeys.selectLanguage)),
          for (final locale in context.supportedLocales)
            _LanguageTile(locale: locale, selected: context.locale == locale),
          const SizedBox(height: AppDimens.spaceS),
        ],
      ),
    );
  }
}

class _LanguageTile extends StatelessWidget {
  const _LanguageTile({required this.locale, required this.selected});

  final Locale locale;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: SizedBox(
        width: 32,
        child: FittedBox(child: CountryFlag.fromLanguageCode(locale.languageCode)),
      ),
      title: Text(locale.nativeName),
      trailing: selected ? const Icon(Icons.check) : const SizedBox.shrink(),
      onTap: () {
        unawaited(context.setLocale(locale));
        context.pop();
      },
    );
  }
}

class AccountMenuSheet extends StatelessWidget {
  const AccountMenuSheet({super.key});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _SheetHeader(title: context.tr(LocaleKeys.account)),
          ListTile(
            leading: const Icon(Icons.person),
            title: Text(GetIt.I<IAuthRepository>().currentUser?.fullName ?? ''),
            subtitle: Text(GetIt.I<IAuthRepository>().currentUser?.email ?? ''),
          ),
          ListTile(
            leading: const Icon(Icons.settings),
            title: Text(context.tr(LocaleKeys.settings)),
            onTap: () {
              context.pop();
            },
          ),
          ListTile(
            leading: const Icon(Icons.settings),
            title: Text(
              context.tr(LocaleKeys.aboutApp),
            ),
            onTap: () {
              context.pop();
            },
          ),
          ListTile(
            leading: const Icon(Icons.logout),
            title: Text(context.tr(LocaleKeys.signOut)),
            onTap: () {
              context.pop();
              unawaited(GetIt.I<IAuthRepository>().signOut());
            },
          ),
          const SizedBox(height: AppDimens.spaceS),
        ],
      ),
    );
  }
}

class _SheetHeader extends StatelessWidget {
  const _SheetHeader({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppDimens.spaceM,
        AppDimens.spaceS,
        AppDimens.spaceM,
        AppDimens.spaceS,
      ),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Text(title, style: Theme.of(context).textTheme.titleMedium),
      ),
    );
  }
}

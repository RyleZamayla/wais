import '../db/repositories.dart';

/// The group older versions of the app used for loans (and insurance). It is retired: new installs
/// do not get it and no new accounts can be added to it, but an existing one is left alone.
const String kLegacyLoanGroupName = 'Loan and Insurance';

/// Where the account of each new plan is kept.
const String kPlansGroupName = 'Plans';

/// The accounts that belong to a plan. They are managed from the plan, not from the Accounts screen.
Map<int, PlanInfo> planByAccount(Iterable<PlanInfo> plans) => {
      for (final p in plans)
        if (p.accountId != null) p.accountId!: p,
    };

bool _isLegacy(AccountGroupInfo g) => g.name.trim().toLowerCase() == kLegacyLoanGroupName.toLowerCase();

/// True for the retired group itself.
bool isLegacyLoanGroup(AccountGroupInfo g) => _isLegacy(g);

/// A loan the old way: an account sitting in the retired group that no plan runs. It still works, but
/// is marked "Plan in need to setup" so it can be moved onto a plan (here, and in exports and backups).
bool needsPlanSetup(AccountInfo a, Iterable<AccountGroupInfo> groups, Map<int, PlanInfo> planAccounts) =>
    !planAccounts.containsKey(a.id) && groups.any((g) => g.id == a.groupId && _isLegacy(g));

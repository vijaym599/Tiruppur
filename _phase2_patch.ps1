$ErrorActionPreference = 'Stop'

function Apply-Spec([string]$path, [string]$spec) {
  $c = Get-Content -Raw -Encoding utf8 $path
  $c = $c -replace "`r`n", "`n"
  $chunks = $spec -split '@@OLD@@\n'
  $count = 0
  foreach ($chunk in $chunks) {
    if ([string]::IsNullOrWhiteSpace($chunk)) { continue }
    $marker = "`n@@NEW@@`n"
    $i = $chunk.IndexOf($marker)
    if ($i -lt 0) { throw "Bad spec chunk in $path" }
    $old = $chunk.Substring(0, $i)
    $new = $chunk.Substring($i + $marker.Length)
    if (-not $c.Contains($old)) { throw "NOT FOUND in ${path}: $old" }
    $c = $c.Replace($old, $new)
    $count++
  }
  [System.IO.File]::WriteAllText($path, $c, (New-Object System.Text.UTF8Encoding($false)))
  Write-Output "Patched $path ($count replacements)"
}

$root = 'D:\Tiruppur'

# ---------------- approvals_screen.dart ----------------
Apply-Spec "$root\lib\features\approvals\approvals_screen.dart" @'
@@OLD@@
import '../../data/repositories/work_repositories.dart';
@@NEW@@
import '../../data/repositories/work_repositories.dart';
import '../../l10n/app_localizations.dart';
@@OLD@@
  Future<void> _review(Map<String, Object?> row) async {
    final qtyCtrl = TextEditingController(text: '${row['quantity']}');
    final noteCtrl = TextEditingController();
    final action = await showModalBottomSheet<String>(
@@NEW@@
  Future<void> _review(Map<String, Object?> row) async {
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    final actor = context.read<AppState>().currentUser;
    final qtyCtrl = TextEditingController(text: '${row['quantity']}');
    final noteCtrl = TextEditingController();
    final action = await showModalBottomSheet<String>(
@@OLD@@
              'Review submission',
              style: Theme.of(ctx).textTheme.titleLarge,
@@NEW@@
              l10n.reviewSubmission,
              style: Theme.of(ctx).textTheme.titleLarge,
@@OLD@@
              'Date: ${row['work_date']}  |  Submitted qty: ${row['quantity']}',
@@NEW@@
              '${l10n.date}: ${row['work_date']}  |  ${l10n.submittedQty('${row['quantity']}')}',
@@OLD@@
              'Rate: ${AppUtils.formatCurrency((row['rate_snapshot'] as num).toDouble())} / piece',
@@NEW@@
              '${l10n.ratePerPiece}: ${AppUtils.formatCurrency((row['rate_snapshot'] as num).toDouble())} ${l10n.perPiece}',
@@OLD@@
              decoration: const InputDecoration(labelText: 'Approved quantity'),
@@NEW@@
              decoration: InputDecoration(labelText: l10n.approvedQuantity),
@@OLD@@
              decoration: const InputDecoration(labelText: 'Note (optional)'),
@@NEW@@
              decoration: InputDecoration(labelText: l10n.noteOptional),
@@OLD@@
                    child: const Text('Reject'),
@@NEW@@
                    child: Text(l10n.reject),
@@OLD@@
                    child: const Text('Approve'),
@@NEW@@
                    child: Text(l10n.approve),
@@OLD@@
    if (action == null) return;
    final messenger = ScaffoldMessenger.of(context);
    final actor = context.read<AppState>().currentUser;
    try {
@@NEW@@
    if (action == null) return;
    try {
@@OLD@@
            approve ? 'Submission approved.' : 'Submission rejected.',
@@NEW@@
            approve ? l10n.submissionApproved : l10n.submissionRejected,
@@OLD@@
        appBar: AppBar(title: const Text('Approvals')),
        body: const EmptyState(
          icon: Icons.lock_outline,
          title: 'Manager access only',
          message: 'Only managers can review submissions.',
        ),
@@NEW@@
        appBar: AppBar(title: Text(l10n.approvals)),
        body: EmptyState(
          icon: Icons.lock_outline,
          title: l10n.managerOnly,
          message: l10n.managerOnlyHint,
        ),
@@OLD@@
        title: const Text('Approvals'),
@@NEW@@
        title: Text(l10n.approvals),
@@OLD@@
              segments: const [
                ButtonSegment(value: 'pending', label: Text('Pending')),
                ButtonSegment(value: 'approved', label: Text('Approved')),
                ButtonSegment(value: 'rejected', label: Text('Rejected')),
              ],
@@NEW@@
              segments: [
                ButtonSegment(value: 'pending', label: Text(l10n.pending)),
                ButtonSegment(value: 'approved', label: Text(l10n.approved)),
                ButtonSegment(value: 'rejected', label: Text(l10n.rejected)),
              ],
@@OLD@@
                  return Center(child: Text('Error: ${snap.error}'));
@@NEW@@
                  return Center(child: Text(l10n.errorPrefix('${snap.error}')));
@@OLD@@
                    title: 'No $_status submissions',
                    message: _status == 'pending'
                        ? 'New worker submissions will appear here for review.'
                        : null,
@@NEW@@
                    title: l10n.noStatusSubmissions(_status),
                    message: _status == 'pending' ? l10n.noData : null,
@@OLD@@
                            '${r['order_no']} / ${r['style_name']}\n${r['work_date']}  |  Qty $qty${approvedQty != null ? ' -> approved $approvedQty' : ''}  |  ${AppUtils.formatCurrency(amount)}',
@@NEW@@
                            '${r['order_no']} / ${r['style_name']}\n${r['work_date']}  |  ${l10n.qty('$qty')}${approvedQty != null ? ' -> ${l10n.approvedQty('$approvedQty')}' : ''}  |  ${AppUtils.formatCurrency(amount)}',
@@OLD@@
                                  child: const Text('Review'),
@@NEW@@
                                  child: Text(l10n.review),
@@OLD@@
                                   label: status == 'approved'
                                       ? 'Approved'
                                       : 'Rejected',
@@NEW@@
                                   label: status == 'approved'
                                       ? l10n.approved
                                       : l10n.rejected,
'@

import 'package:flutter/material.dart';
import '../utils/theme.dart';

// ── Stat Card ─────────────────────────────────────────────────
class StatCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color? color;
  final VoidCallback? onTap;
  const StatCard({super.key, required this.title, required this.value,
      required this.icon, this.color, this.onTap});

  @override
  Widget build(BuildContext context) {
    final c = color ?? AppTheme.primary;
    return GestureDetector(
      onTap: onTap,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: c.withOpacity(0.1), borderRadius: BorderRadius.circular(12)),
              child: Icon(icon, color: c, size: 28),
            ),
            const SizedBox(width: 16),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: TextStyle(color: Colors.grey[600], fontSize: 13)),
              const SizedBox(height: 4),
              Text(value, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
            ])),
            if (onTap != null) const Icon(Icons.chevron_right, color: Colors.grey),
          ]),
        ),
      ),
    );
  }
}

// ── Section Header ────────────────────────────────────────────
class SectionHeader extends StatelessWidget {
  final String title;
  final String? action;
  final VoidCallback? onAction;
  const SectionHeader({super.key, required this.title, this.action, this.onAction});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(0, 16, 0, 8),
      child: Row(children: [
        Expanded(child: Text(title,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppTheme.primary))),
        if (action != null)
          TextButton(onPressed: onAction, child: Text(action!)),
      ]),
    );
  }
}

// ── Empty State ────────────────────────────────────────────────
class EmptyState extends StatelessWidget {
  final String message;
  final IconData? icon;
  const EmptyState({super.key, required this.message, this.icon});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon ?? Icons.inbox_outlined, size: 64, color: Colors.grey[400]),
          const SizedBox(height: 16),
          Text(message, textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey[600], fontSize: 15)),
        ]),
      ),
    );
  }
}

// ── Loading Widget ────────────────────────────────────────────
class LoadingWidget extends StatelessWidget {
  const LoadingWidget({super.key});
  @override
  Widget build(BuildContext context) =>
      const Center(child: CircularProgressIndicator(color: AppTheme.primary));
}

// ── Status Chip ────────────────────────────────────────────────
class StatusChip extends StatelessWidget {
  final String status;
  const StatusChip({super.key, required this.status});

  Color get _color {
    switch (status.toLowerCase()) {
      case 'paid': case 'present': case 'approved': return AppTheme.success;
      case 'pending': case 'absent': return AppTheme.danger;
      case 'partial': case 'late': return AppTheme.warning;
      case 'waived': return Colors.grey;
      default: return AppTheme.primary;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: _color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _color.withOpacity(0.4)),
      ),
      child: Text(status.toUpperCase(),
          style: TextStyle(color: _color, fontSize: 11, fontWeight: FontWeight.bold)),
    );
  }
}

// ── App Text Field ────────────────────────────────────────────
class AppTextField extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final bool obscure;
  final TextInputType? keyboardType;
  final String? Function(String?)? validator;
  final IconData? prefixIcon;
  final int? maxLines;
  const AppTextField({super.key, required this.label, required this.controller,
      this.obscure = false, this.keyboardType, this.validator, this.prefixIcon, this.maxLines});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextFormField(
        controller: controller,
        obscureText: obscure,
        keyboardType: keyboardType,
        validator: validator,
        maxLines: obscure ? 1 : (maxLines ?? 1),
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: prefixIcon != null ? Icon(prefixIcon, color: AppTheme.primary) : null,
        ),
      ),
    );
  }
}

// ── Notice Card ───────────────────────────────────────────────
class NoticeCard extends StatelessWidget {
  final Map<String, dynamic> notice;
  final VoidCallback? onDelete;
  const NoticeCard({super.key, required this.notice, this.onDelete});

  @override
  Widget build(BuildContext context) {
    final urgent = notice['isUrgent'] == true;
    return Card(
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: urgent ? AppTheme.danger.withOpacity(0.15) : AppTheme.primary.withOpacity(0.1),
          child: Icon(urgent ? Icons.priority_high : Icons.notifications,
              color: urgent ? AppTheme.danger : AppTheme.primary),
        ),
        title: Text(notice['title'] ?? '', style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(notice['message'] ?? '', maxLines: 2, overflow: TextOverflow.ellipsis),
          const SizedBox(height: 4),
          Row(children: [
            StatusChip(status: notice['target'] ?? 'all'),
            if (urgent) ...[const SizedBox(width: 6), const StatusChip(status: 'urgent')],
          ]),
        ]),
        trailing: onDelete != null
            ? IconButton(icon: const Icon(Icons.delete_outline, color: Colors.red), onPressed: onDelete)
            : null,
        isThreeLine: true,
      ),
    );
  }
}

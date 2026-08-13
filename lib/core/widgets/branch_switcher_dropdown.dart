import 'package:flutter/material.dart';
import '../services/branch_context_controller.dart';
import '../theme/admin_theme.dart';

class BranchSwitcherDropdown extends StatelessWidget {
  final VoidCallback? onAddBranchRequested;

  const BranchSwitcherDropdown({super.key, this.onAddBranchRequested});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: BranchContextController.instance,
      builder: (context, _) {
        final controller = BranchContextController.instance;
        final selectedId = controller.selectedBranchId;
        final branches = controller.branches;

        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          decoration: BoxDecoration(
            color: AdminTheme.cardBg,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AdminTheme.borderColor),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String?>(
              value: selectedId,
              dropdownColor: AdminTheme.cardBg,
              icon: const Icon(Icons.keyboard_arrow_down_rounded, color: AdminTheme.accentColor),
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AdminTheme.textPrimary),
              items: [
                const DropdownMenuItem<String?>(
                  value: null,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.storefront_rounded, size: 18, color: AdminTheme.accentColor),
                      SizedBox(width: 8),
                      Text('Բոլոր մասնաճյուղերը (All Branches)'),
                    ],
                  ),
                ),
                ...branches.map((b) => DropdownMenuItem<String?>(
                      value: b.id,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.location_on_outlined, size: 18, color: AdminTheme.successColor),
                          const SizedBox(width: 8),
                          Text(b.name),
                        ],
                      ),
                    )),
              ],
              onChanged: (newVal) {
                controller.selectBranch(newVal);
              },
            ),
          ),
        );
      },
    );
  }
}

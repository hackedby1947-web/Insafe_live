import 'package:flutter/material.dart';

import '../models/withdraw_models.dart';
import 'method_logo.dart';

/// History ট্যাবের একটি রিকোয়েস্ট কার্ড
class WithdrawRequestTile extends StatelessWidget {
  const WithdrawRequestTile({
    super.key,
    required this.item,
    this.onCancel,
    this.onCopyTrx,
  });

  final WithdrawRequestModel item;
  final VoidCallback? onCancel;
  final VoidCallback? onCopyTrx;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1A0A2E),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: item.statusColor.withOpacity(0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Icon(item.statusIcon, color: item.statusColor, size: 20),
            const SizedBox(width: 8),
            Text(
              item.statusLabel.isNotEmpty ? item.statusLabel : item.status,
              style: TextStyle(
                color: item.statusColor,
                fontSize: 13,
                fontWeight: FontWeight.bold,
              ),
            ),
            const Spacer(),
            Text(
              '৳${item.bdtAmount.toStringAsFixed(2)}',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 17,
                fontWeight: FontWeight.bold,
              ),
            ),
          ]),

          const SizedBox(height: 12),
          Divider(color: Colors.white.withOpacity(0.06), height: 1),
          const SizedBox(height: 12),

          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('মেথড',
                    style: TextStyle(color: Colors.white38, fontSize: 12)),
                Row(children: [
                  MethodLogo(methodKey: item.paymentMethod, size: 14),
                  const SizedBox(width: 6),
                  Text('${item.methodLabel} · ${item.accountNumber}',
                      style: const TextStyle(
                          color: Colors.white70, fontSize: 12)),
                ]),
              ],
            ),
          ),
          _row(
            'কাটা হয়েছে',
            '${item.amount} ${item.currency == 'coin' ? '🪙' : '💎'}',
          ),
          if (item.createdAt != null) _row('রিকোয়েস্ট', _date(item.createdAt!)),
          if (item.processedAt != null) _row('সম্পন্ন', _date(item.processedAt!)),

          if (item.trxId != null) ...[
            const SizedBox(height: 8),
            InkWell(
              onTap: onCopyTrx,
              borderRadius: BorderRadius.circular(8),
              child: Container(
                padding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: const Color(0xFF1A3A2A),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                      color: const Color(0xFF27AE60).withOpacity(0.3)),
                ),
                child: Row(children: [
                  const Text('TrxID: ',
                      style: TextStyle(color: Colors.white54, fontSize: 12)),
                  Expanded(
                    child: Text(
                      item.trxId!,
                      style: const TextStyle(
                        color: Color(0xFF27AE60),
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        fontFamily: 'monospace',
                      ),
                    ),
                  ),
                  const Icon(Icons.copy_rounded,
                      color: Colors.white38, size: 15),
                ]),
              ),
            ),
          ],

          if (item.status == 'rejected' && item.adminNote != null) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFF3A1A1A),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Icon(Icons.info_outline_rounded,
                    color: Color(0xFFE74C3C), size: 15),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    item.adminNote!,
                    style: const TextStyle(color: Colors.white70, fontSize: 12),
                  ),
                ),
              ]),
            ),
          ],

          if (onCancel != null) ...[
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: onCancel,
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFFE74C3C),
                  side: const BorderSide(color: Color(0xFFE74C3C)),
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                ),
                child: const Text('রিকোয়েস্ট বাতিল করুন',
                    style: TextStyle(fontSize: 13)),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _row(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label,
              style: const TextStyle(color: Colors.white38, fontSize: 12)),
          Text(value,
              style: const TextStyle(color: Colors.white70, fontSize: 12)),
        ],
      ),
    );
  }

  String _date(DateTime d) {
    final l = d.toLocal();
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    final h = l.hour % 12 == 0 ? 12 : l.hour % 12;
    final ampm = l.hour >= 12 ? 'PM' : 'AM';
    final min = l.minute.toString().padLeft(2, '0');
    return '${l.day} ${months[l.month - 1]}, $h:$min $ampm';
  }
}
// import 'package:flutter/material.dart';
//
// import '../models/withdraw_models.dart';
//
// /// History ট্যাবের একটি রিকোয়েস্ট কার্ড
// class WithdrawRequestTile extends StatelessWidget {
//   const WithdrawRequestTile({
//     super.key,
//     required this.item,
//     this.onCancel,
//     this.onCopyTrx,
//   });
//
//   final WithdrawRequestModel item;
//   final VoidCallback? onCancel;
//   final VoidCallback? onCopyTrx;
//
//   @override
//   Widget build(BuildContext context) {
//     return Container(
//       margin: const EdgeInsets.only(bottom: 12),
//       padding: const EdgeInsets.all(16),
//       decoration: BoxDecoration(
//         color: const Color(0xFF1A0A2E),
//         borderRadius: BorderRadius.circular(14),
//         border: Border.all(color: item.statusColor.withOpacity(0.35)),
//       ),
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           Row(children: [
//             Icon(item.statusIcon, color: item.statusColor, size: 20),
//             const SizedBox(width: 8),
//             Text(
//               item.statusLabel.isNotEmpty ? item.statusLabel : item.status,
//               style: TextStyle(
//                 color: item.statusColor,
//                 fontSize: 13,
//                 fontWeight: FontWeight.bold,
//               ),
//             ),
//             const Spacer(),
//             Text(
//               '৳${item.bdtAmount.toStringAsFixed(2)}',
//               style: const TextStyle(
//                 color: Colors.white,
//                 fontSize: 17,
//                 fontWeight: FontWeight.bold,
//               ),
//             ),
//           ]),
//
//           const SizedBox(height: 12),
//           Divider(color: Colors.white.withOpacity(0.06), height: 1),
//           const SizedBox(height: 12),
//
//           _row('মেথড', '${item.methodLabel} · ${item.accountNumber}'),
//           _row(
//             'কাটা হয়েছে',
//             '${item.amount} ${item.currency == 'coin' ? '🪙' : '💎'}',
//           ),
//           if (item.createdAt != null) _row('রিকোয়েস্ট', _date(item.createdAt!)),
//           if (item.processedAt != null) _row('সম্পন্ন', _date(item.processedAt!)),
//
//           if (item.trxId != null) ...[
//             const SizedBox(height: 8),
//             InkWell(
//               onTap: onCopyTrx,
//               borderRadius: BorderRadius.circular(8),
//               child: Container(
//                 padding:
//                     const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
//                 decoration: BoxDecoration(
//                   color: const Color(0xFF1A3A2A),
//                   borderRadius: BorderRadius.circular(8),
//                   border: Border.all(
//                       color: const Color(0xFF27AE60).withOpacity(0.3)),
//                 ),
//                 child: Row(children: [
//                   const Text('TrxID: ',
//                       style: TextStyle(color: Colors.white54, fontSize: 12)),
//                   Expanded(
//                     child: Text(
//                       item.trxId!,
//                       style: const TextStyle(
//                         color: Color(0xFF27AE60),
//                         fontSize: 13,
//                         fontWeight: FontWeight.bold,
//                         fontFamily: 'monospace',
//                       ),
//                     ),
//                   ),
//                   const Icon(Icons.copy_rounded,
//                       color: Colors.white38, size: 15),
//                 ]),
//               ),
//             ),
//           ],
//
//           if (item.status == 'rejected' && item.adminNote != null) ...[
//             const SizedBox(height: 8),
//             Container(
//               padding: const EdgeInsets.all(10),
//               decoration: BoxDecoration(
//                 color: const Color(0xFF3A1A1A),
//                 borderRadius: BorderRadius.circular(8),
//               ),
//               child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
//                 const Icon(Icons.info_outline_rounded,
//                     color: Color(0xFFE74C3C), size: 15),
//                 const SizedBox(width: 8),
//                 Expanded(
//                   child: Text(
//                     item.adminNote!,
//                     style: const TextStyle(color: Colors.white70, fontSize: 12),
//                   ),
//                 ),
//               ]),
//             ),
//           ],
//
//           if (onCancel != null) ...[
//             const SizedBox(height: 12),
//             SizedBox(
//               width: double.infinity,
//               child: OutlinedButton(
//                 onPressed: onCancel,
//                 style: OutlinedButton.styleFrom(
//                   foregroundColor: const Color(0xFFE74C3C),
//                   side: const BorderSide(color: Color(0xFFE74C3C)),
//                   padding: const EdgeInsets.symmetric(vertical: 10),
//                   shape: RoundedRectangleBorder(
//                       borderRadius: BorderRadius.circular(10)),
//                 ),
//                 child: const Text('রিকোয়েস্ট বাতিল করুন',
//                     style: TextStyle(fontSize: 13)),
//               ),
//             ),
//           ],
//         ],
//       ),
//     );
//   }
//
//   Widget _row(String label, String value) {
//     return Padding(
//       padding: const EdgeInsets.only(bottom: 6),
//       child: Row(
//         mainAxisAlignment: MainAxisAlignment.spaceBetween,
//         children: [
//           Text(label,
//               style: const TextStyle(color: Colors.white38, fontSize: 12)),
//           Text(value,
//               style: const TextStyle(color: Colors.white70, fontSize: 12)),
//         ],
//       ),
//     );
//   }
//
//   String _date(DateTime d) {
//     final l = d.toLocal();
//     const months = [
//       'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
//       'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
//     ];
//     final h = l.hour % 12 == 0 ? 12 : l.hour % 12;
//     final ampm = l.hour >= 12 ? 'PM' : 'AM';
//     final min = l.minute.toString().padLeft(2, '0');
//     return '${l.day} ${months[l.month - 1]}, $h:$min $ampm';
//   }
// }

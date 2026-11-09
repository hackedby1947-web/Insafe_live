// import 'package:flutter/material.dart';
// import 'package:flutter/services.dart';
// import 'package:flutter_bloc/flutter_bloc.dart';
//
// import '../../../core/api/wallet_api.dart';
// import '../../../core/di/injection.dart';
// import '../../auth/bloc/auth_bloc.dart';
// import '../models/withdraw_models.dart';
// import '../widgets/withdraw_request_tile.dart';
//
// const _kBg = Color(0xFF0F0A1A);
// const _kCard = Color(0xFF1A0A2E);
// const _kField = Color(0xFF2D1B4E);
// const _kBorder = Color(0xFF2D1B4E);
// const _kAccent = Color(0xFF6C3483);
// const _kGold = Color(0xFFFFD700);
// const _kGreen = Color(0xFF27AE60);
// const _kRed = Color(0xFFE74C3C);
//
// class WithdrawScreen extends StatefulWidget {
//   const WithdrawScreen({super.key});
//
//   @override
//   State<WithdrawScreen> createState() => _WithdrawScreenState();
// }
//
// class _WithdrawScreenState extends State<WithdrawScreen>
//     with SingleTickerProviderStateMixin {
//   late final TabController _tabs;
//
//   @override
//   void initState() {
//     super.initState();
//     _tabs = TabController(length: 2, vsync: this);
//   }
//
//   @override
//   void dispose() {
//     _tabs.dispose();
//     super.dispose();
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       backgroundColor: _kBg,
//       appBar: AppBar(
//         backgroundColor: _kBg,
//         title: const Text('Withdraw'),
//         bottom: TabBar(
//           controller: _tabs,
//           labelColor: _kGold,
//           unselectedLabelColor: Colors.white38,
//           indicatorColor: _kGold,
//           tabs: const [
//             Tab(text: '💸 Withdraw'),
//             Tab(text: '🧾 History'),
//           ],
//         ),
//       ),
//       body: TabBarView(
//         controller: _tabs,
//         children: [
//           _WithdrawForm(onDone: () => _tabs.animateTo(1)),
//           const WithdrawHistoryTab(),
//         ],
//       ),
//     );
//   }
// }
//
// // ── Withdraw form ────────────────────────────────────────────────────────────
//
// class _WithdrawForm extends StatefulWidget {
//   const _WithdrawForm({required this.onDone});
//
//   final VoidCallback onDone;
//
//   @override
//   State<_WithdrawForm> createState() => _WithdrawFormState();
// }
//
// class _WithdrawFormState extends State<_WithdrawForm> {
//   final _amountCtrl = TextEditingController();
//   final _numberCtrl = TextEditingController();
//   final _nameCtrl = TextEditingController();
//
//   WithdrawConfig? _config;
//   bool _loading = true;
//   bool _submitting = false;
//   String? _loadError;
//   String? _formError;
//
//   String? _method;
//   String _accountType = 'personal';
//
//   @override
//   void initState() {
//     super.initState();
//     _load();
//   }
//
//   @override
//   void dispose() {
//     _amountCtrl.dispose();
//     _numberCtrl.dispose();
//     _nameCtrl.dispose();
//     super.dispose();
//   }
//
//   Future<void> _load() async {
//     setState(() {
//       _loading = true;
//       _loadError = null;
//     });
//     try {
//       final cfg = await getIt<WalletApi>().getWithdrawConfig();
//       if (!mounted) return;
//       setState(() {
//         _config = cfg;
//         _method ??= cfg.methods.isNotEmpty ? cfg.methods.first.key : null;
//         _loading = false;
//       });
//     } catch (e) {
//       if (!mounted) return;
//       setState(() {
//         _loadError = e is WithdrawException ? e.message : 'লোড করা যায়নি।';
//         _loading = false;
//       });
//     }
//   }
//
//   int get _amount => int.tryParse(_amountCtrl.text.trim()) ?? 0;
//
//   double get _bdtPreview => _config == null ? 0 : _config!.toBdt(_amount);
//
//   /// সাবমিটের আগে ক্লায়েন্ট-সাইড চেক — সার্ভারও একই নিয়ম আবার যাচাই করে
//   String? _validate() {
//     final cfg = _config;
//     if (cfg == null) return null;
//
//     if (_method == null) return 'পেমেন্ট মেথড সিলেক্ট করুন।';
//     if (_amount <= 0) return 'অ্যামাউন্ট লিখুন।';
//     if (_amount < cfg.minAmount) {
//       return 'সর্বনিম্ন ${_fmt(cfg.minAmount)} ${cfg.unitLabel} উইথড্র করা যাবে।';
//     }
//     if (_amount > cfg.maxAmount) {
//       return 'একবারে সর্বোচ্চ ${_fmt(cfg.maxAmount)} ${cfg.unitLabel} উইথড্র করা যাবে।';
//     }
//     if (_amount > cfg.available) return 'আপনার পর্যাপ্ত ব্যালেন্স নেই।';
//
//     return BdNumber.validate(_numberCtrl.text);
//   }
//
//   Future<void> _submit() async {
//     FocusScope.of(context).unfocus();
//
//     final error = _validate();
//     if (error != null) {
//       setState(() => _formError = error);
//       return;
//     }
//
//     final confirmed = await _showConfirmSheet();
//     if (confirmed != true) return;
//
//     setState(() {
//       _submitting = true;
//       _formError = null;
//     });
//
//     try {
//       await getIt<WalletApi>().requestWithdrawal(
//         amount: _amount,
//         method: _method!,
//         accountNumber: BdNumber.normalize(_numberCtrl.text),
//         accountType: _accountType,
//         holderName: _nameCtrl.text,
//       );
//       if (!mounted) return;
//
//       // ব্যালেন্স কেটে গেছে — প্রোফাইল/ওয়ালেট সিঙ্ক করি
//       context.read<AuthBloc>().add(RefreshUserEvent());
//
//       _amountCtrl.clear();
//       _numberCtrl.clear();
//       _nameCtrl.clear();
//
//       await _showSuccessDialog();
//       if (!mounted) return;
//
//       await _load(); // hasPending আপডেট হবে
//       widget.onDone();
//     } catch (e) {
//       if (!mounted) return;
//       setState(() {
//         _formError = e is WithdrawException ? e.message : 'রিকোয়েস্ট পাঠানো যায়নি।';
//       });
//     } finally {
//       if (mounted) setState(() => _submitting = false);
//     }
//   }
//
//   Future<bool?> _showConfirmSheet() {
//     final cfg = _config!;
//     final method = cfg.methods.firstWhere((m) => m.key == _method);
//     final number = BdNumber.normalize(_numberCtrl.text);
//
//     return showModalBottomSheet<bool>(
//       context: context,
//       backgroundColor: _kCard,
//       isScrollControlled: true,
//       shape: const RoundedRectangleBorder(
//         borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
//       ),
//       builder: (ctx) => Padding(
//         padding: EdgeInsets.only(
//           left: 20,
//           right: 20,
//           top: 20,
//           bottom: 20 + MediaQuery.of(ctx).viewInsets.bottom,
//         ),
//         child: Column(
//           mainAxisSize: MainAxisSize.min,
//           crossAxisAlignment: CrossAxisAlignment.start,
//           children: [
//             const Center(
//               child: Text('রিকোয়েস্ট নিশ্চিত করুন',
//                   style: TextStyle(
//                       color: Colors.white,
//                       fontSize: 16,
//                       fontWeight: FontWeight.bold)),
//             ),
//             const SizedBox(height: 18),
//             _confirmRow('অ্যামাউন্ট',
//                 '${_fmt(_amount)} ${cfg.emoji}'),
//             _confirmRow('আপনি পাবেন', '৳${_bdtPreview.toStringAsFixed(2)}',
//                 highlight: true),
//             _confirmRow('মেথড', method.label),
//             _confirmRow('নম্বর', number),
//             _confirmRow('অ্যাকাউন্ট টাইপ',
//                 _accountType == 'agent' ? 'Agent' : 'Personal'),
//             const SizedBox(height: 14),
//             Container(
//               padding: const EdgeInsets.all(12),
//               decoration: BoxDecoration(
//                 color: const Color(0xFF3A2A0A),
//                 borderRadius: BorderRadius.circular(10),
//                 border: Border.all(color: _kGold.withOpacity(0.25)),
//               ),
//               child: const Row(children: [
//                 Icon(Icons.info_outline_rounded, color: _kGold, size: 18),
//                 SizedBox(width: 10),
//                 Expanded(
//                   child: Text(
//                     'নম্বর ভুল হলে টাকা ফেরত পাওয়া যাবে না। ভালো করে মিলিয়ে নিন।',
//                     style: TextStyle(color: Colors.white70, fontSize: 12),
//                   ),
//                 ),
//               ]),
//             ),
//             const SizedBox(height: 18),
//             Row(children: [
//               Expanded(
//                 child: OutlinedButton(
//                   onPressed: () => Navigator.pop(ctx, false),
//                   style: OutlinedButton.styleFrom(
//                     foregroundColor: Colors.white70,
//                     side: const BorderSide(color: _kAccent),
//                     padding: const EdgeInsets.symmetric(vertical: 14),
//                     shape: RoundedRectangleBorder(
//                         borderRadius: BorderRadius.circular(12)),
//                   ),
//                   child: const Text('বাতিল'),
//                 ),
//               ),
//               const SizedBox(width: 12),
//               Expanded(
//                 child: ElevatedButton(
//                   onPressed: () => Navigator.pop(ctx, true),
//                   style: ElevatedButton.styleFrom(
//                     backgroundColor: _kGreen,
//                     foregroundColor: Colors.white,
//                     padding: const EdgeInsets.symmetric(vertical: 14),
//                     shape: RoundedRectangleBorder(
//                         borderRadius: BorderRadius.circular(12)),
//                   ),
//                   child: const Text('কনফার্ম',
//                       style: TextStyle(fontWeight: FontWeight.bold)),
//                 ),
//               ),
//             ]),
//           ],
//         ),
//       ),
//     );
//   }
//
//   Widget _confirmRow(String label, String value, {bool highlight = false}) {
//     return Padding(
//       padding: const EdgeInsets.only(bottom: 10),
//       child: Row(
//         mainAxisAlignment: MainAxisAlignment.spaceBetween,
//         children: [
//           Text(label,
//               style: const TextStyle(color: Colors.white54, fontSize: 13)),
//           Text(value,
//               style: TextStyle(
//                 color: highlight ? _kGreen : Colors.white,
//                 fontSize: highlight ? 16 : 14,
//                 fontWeight: FontWeight.bold,
//               )),
//         ],
//       ),
//     );
//   }
//
//   Future<void> _showSuccessDialog() {
//     return showDialog<void>(
//       context: context,
//       builder: (ctx) => AlertDialog(
//         backgroundColor: _kCard,
//         shape:
//             RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
//         content: Column(
//           mainAxisSize: MainAxisSize.min,
//           children: [
//             const Icon(Icons.check_circle_rounded, color: _kGreen, size: 56),
//             const SizedBox(height: 14),
//             const Text('রিকোয়েস্ট জমা হয়েছে',
//                 style: TextStyle(
//                     color: Colors.white,
//                     fontSize: 17,
//                     fontWeight: FontWeight.bold)),
//             const SizedBox(height: 8),
//             const Text(
//               'অ্যাডমিন অ্যাপ্রুভ করার পর আপনার নম্বরে টাকা পাঠানো হবে। '
//               'স্ট্যাটাস History ট্যাবে দেখতে পারবেন।',
//               textAlign: TextAlign.center,
//               style: TextStyle(color: Colors.white54, fontSize: 13),
//             ),
//           ],
//         ),
//         actions: [
//           TextButton(
//             onPressed: () => Navigator.pop(ctx),
//             child: const Text('ঠিক আছে', style: TextStyle(color: _kGold)),
//           ),
//         ],
//       ),
//     );
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     if (_loading) {
//       return const Center(child: CircularProgressIndicator(color: _kGold));
//     }
//
//     if (_loadError != null) {
//       return Center(
//         child: Column(mainAxisSize: MainAxisSize.min, children: [
//           const Icon(Icons.wifi_off_rounded, color: Colors.white24, size: 48),
//           const SizedBox(height: 12),
//           Text(_loadError!,
//               style: const TextStyle(color: Colors.white54, fontSize: 13)),
//           const SizedBox(height: 12),
//           TextButton(
//             onPressed: _load,
//             child: const Text('আবার চেষ্টা করুন',
//                 style: TextStyle(color: _kGold)),
//           ),
//         ]),
//       );
//     }
//
//     final cfg = _config!;
//
//     return RefreshIndicator(
//       color: _kGold,
//       backgroundColor: _kCard,
//       onRefresh: _load,
//       child: ListView(
//         padding: const EdgeInsets.all(16),
//         children: [
//           _balanceCard(cfg),
//           const SizedBox(height: 16),
//           if (cfg.hasPending) _pendingBanner() else _form(cfg),
//           const SizedBox(height: 24),
//           _noticeCard(cfg),
//           const SizedBox(height: 20),
//         ],
//       ),
//     );
//   }
//
//   // ── Sections ──────────────────────────────────────────────────────────────
//
//   Widget _balanceCard(WithdrawConfig cfg) {
//     return Container(
//       padding: const EdgeInsets.all(22),
//       decoration: BoxDecoration(
//         gradient: const LinearGradient(
//           colors: [Color(0xFF2D1B4E), Color(0xFF1A0A2E)],
//         ),
//         borderRadius: BorderRadius.circular(16),
//         border: Border.all(color: _kAccent),
//       ),
//       child: Column(children: [
//         Text('${cfg.emoji} Withdrawable ${cfg.unitLabel}',
//             style: const TextStyle(color: Colors.white70, fontSize: 13)),
//         const SizedBox(height: 8),
//         Text(
//           _fmt(cfg.available),
//           style: const TextStyle(
//             color: Color(0xFF3498DB),
//             fontSize: 40,
//             fontWeight: FontWeight.w700,
//           ),
//         ),
//         const SizedBox(height: 4),
//         Text(
//           '≈ ৳${cfg.toBdt(cfg.available).toStringAsFixed(2)}',
//           style: const TextStyle(color: Colors.white54, fontSize: 13),
//         ),
//         const SizedBox(height: 2),
//         Text(
//           '1000 ${cfg.emoji} = ৳${(cfg.rateBdt * 1000).toStringAsFixed(2)}',
//           style: const TextStyle(color: Colors.white24, fontSize: 11),
//         ),
//       ]),
//     );
//   }
//
//   Widget _pendingBanner() {
//     return Container(
//       padding: const EdgeInsets.all(18),
//       decoration: BoxDecoration(
//         color: const Color(0xFF3A2A0A),
//         borderRadius: BorderRadius.circular(16),
//         border: Border.all(color: _kGold.withOpacity(0.3)),
//       ),
//       child: Column(children: [
//         const Icon(Icons.hourglass_top_rounded, color: _kGold, size: 34),
//         const SizedBox(height: 10),
//         const Text('একটি রিকোয়েস্ট প্রসেসিং-এ আছে',
//             style: TextStyle(
//                 color: Colors.white,
//                 fontSize: 15,
//                 fontWeight: FontWeight.bold)),
//         const SizedBox(height: 6),
//         const Text(
//           'আগের রিকোয়েস্টটি সম্পন্ন হলে নতুন উইথড্র করতে পারবেন।',
//           textAlign: TextAlign.center,
//           style: TextStyle(color: Colors.white54, fontSize: 12),
//         ),
//         const SizedBox(height: 12),
//         TextButton(
//           onPressed: widget.onDone,
//           child: const Text('History দেখুন', style: TextStyle(color: _kGold)),
//         ),
//       ]),
//     );
//   }
//
//   Widget _form(WithdrawConfig cfg) {
//     return Container(
//       padding: const EdgeInsets.all(18),
//       decoration: BoxDecoration(
//         color: _kCard,
//         borderRadius: BorderRadius.circular(16),
//         border: Border.all(color: _kBorder),
//       ),
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           const Text('পেমেন্ট মেথড',
//               style: TextStyle(color: Colors.white54, fontSize: 12)),
//           const SizedBox(height: 10),
//           Row(
//             children: cfg.methods.map((m) {
//               final selected = m.key == _method;
//               return Expanded(
//                 child: Padding(
//                   padding: const EdgeInsets.only(right: 8),
//                   child: GestureDetector(
//                     onTap: () => setState(() {
//                       _method = m.key;
//                       _formError = null;
//                     }),
//                     child: AnimatedContainer(
//                       duration: const Duration(milliseconds: 150),
//                       padding: const EdgeInsets.symmetric(vertical: 14),
//                       decoration: BoxDecoration(
//                         color: selected
//                             ? m.color.withOpacity(0.18)
//                             : _kField,
//                         borderRadius: BorderRadius.circular(12),
//                         border: Border.all(
//                           color: selected ? m.color : Colors.transparent,
//                           width: 1.5,
//                         ),
//                       ),
//                       child: Column(children: [
//                         Icon(Icons.account_balance_wallet_rounded,
//                             color: selected ? m.color : Colors.white38,
//                             size: 20),
//                         const SizedBox(height: 6),
//                         Text(m.label,
//                             style: TextStyle(
//                               color: selected ? Colors.white : Colors.white54,
//                               fontSize: 12,
//                               fontWeight:
//                                   selected ? FontWeight.bold : FontWeight.normal,
//                             )),
//                       ]),
//                     ),
//                   ),
//                 ),
//               );
//             }).toList(),
//           ),
//
//           const SizedBox(height: 18),
//
//           // ── Amount ──────────────────────────────────────────────────────
//           Text('${cfg.unitLabel} to withdraw',
//               style: const TextStyle(color: Colors.white54, fontSize: 12)),
//           const SizedBox(height: 6),
//           TextField(
//             controller: _amountCtrl,
//             keyboardType: TextInputType.number,
//             inputFormatters: [FilteringTextInputFormatter.digitsOnly],
//             style: const TextStyle(color: Colors.white, fontSize: 16),
//             onChanged: (_) => setState(() => _formError = null),
//             decoration: InputDecoration(
//               hintText: 'সর্বনিম্ন ${_fmt(cfg.minAmount)}',
//               hintStyle: const TextStyle(color: Colors.white24),
//               filled: true,
//               fillColor: _kField,
//               border: OutlineInputBorder(
//                 borderRadius: BorderRadius.circular(10),
//                 borderSide: BorderSide.none,
//               ),
//               suffixText: cfg.emoji,
//               suffixStyle: const TextStyle(fontSize: 16),
//             ),
//           ),
//
//           const SizedBox(height: 10),
//           Wrap(
//             spacing: 8,
//             runSpacing: 8,
//             children: [
//               ..._quickAmounts(cfg).map((amt) => _chip(
//                     '${_fmt(amt)} ${cfg.emoji}',
//                     () => setState(() {
//                       _amountCtrl.text = amt.toString();
//                       _formError = null;
//                     }),
//                   )),
//               if (cfg.available >= cfg.minAmount)
//                 _chip('All', () => setState(() {
//                       _amountCtrl.text = cfg.available.toString();
//                       _formError = null;
//                     })),
//             ],
//           ),
//
//           if (_amount > 0) ...[
//             const SizedBox(height: 12),
//             Container(
//               padding: const EdgeInsets.all(12),
//               decoration: BoxDecoration(
//                 color: const Color(0xFF1A3A2A),
//                 borderRadius: BorderRadius.circular(10),
//                 border: Border.all(color: _kGreen.withOpacity(0.3)),
//               ),
//               child: Row(
//                 mainAxisAlignment: MainAxisAlignment.center,
//                 children: [
//                   const Text('আপনি পাবেন: ',
//                       style: TextStyle(color: Colors.white54, fontSize: 13)),
//                   Text('৳${_bdtPreview.toStringAsFixed(2)}',
//                       style: const TextStyle(
//                           color: _kGreen,
//                           fontSize: 16,
//                           fontWeight: FontWeight.bold)),
//                 ],
//               ),
//             ),
//           ],
//
//           const SizedBox(height: 18),
//
//           // ── Number ──────────────────────────────────────────────────────
//           const Text('মোবাইল নম্বর',
//               style: TextStyle(color: Colors.white54, fontSize: 12)),
//           const SizedBox(height: 6),
//           TextField(
//             controller: _numberCtrl,
//             keyboardType: TextInputType.phone,
//             maxLength: 14,
//             inputFormatters: [
//               FilteringTextInputFormatter.allow(RegExp(r'[0-9+]')),
//             ],
//             style: const TextStyle(color: Colors.white, fontSize: 16),
//             onChanged: (_) => setState(() => _formError = null),
//             decoration: InputDecoration(
//               counterText: '',
//               hintText: '017XXXXXXXX',
//               hintStyle: const TextStyle(color: Colors.white24),
//               filled: true,
//               fillColor: _kField,
//               prefixIcon:
//                   const Icon(Icons.phone_android_rounded, color: Colors.white38),
//               border: OutlineInputBorder(
//                 borderRadius: BorderRadius.circular(10),
//                 borderSide: BorderSide.none,
//               ),
//             ),
//           ),
//
//           const SizedBox(height: 14),
//
//           // ── Account type ────────────────────────────────────────────────
//           const Text('অ্যাকাউন্ট টাইপ',
//               style: TextStyle(color: Colors.white54, fontSize: 12)),
//           const SizedBox(height: 8),
//           Row(
//             children: [
//               _typeOption('personal', 'Personal'),
//               const SizedBox(width: 10),
//               _typeOption('agent', 'Agent'),
//             ],
//           ),
//
//           const SizedBox(height: 14),
//
//           // ── Holder name (optional) ──────────────────────────────────────
//           const Text('অ্যাকাউন্ট হোল্ডারের নাম (ঐচ্ছিক)',
//               style: TextStyle(color: Colors.white54, fontSize: 12)),
//           const SizedBox(height: 6),
//           TextField(
//             controller: _nameCtrl,
//             textCapitalization: TextCapitalization.words,
//             maxLength: 100,
//             style: const TextStyle(color: Colors.white, fontSize: 15),
//             decoration: InputDecoration(
//               counterText: '',
//               hintText: 'যেমন: Robiul Islam',
//               hintStyle: const TextStyle(color: Colors.white24),
//               filled: true,
//               fillColor: _kField,
//               border: OutlineInputBorder(
//                 borderRadius: BorderRadius.circular(10),
//                 borderSide: BorderSide.none,
//               ),
//             ),
//           ),
//
//           if (_formError != null) ...[
//             const SizedBox(height: 10),
//             Row(children: [
//               const Icon(Icons.error_outline_rounded, color: _kRed, size: 16),
//               const SizedBox(width: 6),
//               Expanded(
//                 child: Text(_formError!,
//                     style: const TextStyle(color: _kRed, fontSize: 12)),
//               ),
//             ]),
//           ],
//
//           const SizedBox(height: 18),
//
//           SizedBox(
//             width: double.infinity,
//             height: 48,
//             child: ElevatedButton(
//               onPressed: _submitting ? null : _submit,
//               style: ElevatedButton.styleFrom(
//                 backgroundColor: const Color(0xFF9B59B6),
//                 disabledBackgroundColor: const Color(0xFF9B59B6).withOpacity(0.4),
//                 foregroundColor: Colors.white,
//                 shape: RoundedRectangleBorder(
//                     borderRadius: BorderRadius.circular(12)),
//               ),
//               child: _submitting
//                   ? const SizedBox(
//                       width: 20,
//                       height: 20,
//                       child: CircularProgressIndicator(
//                           strokeWidth: 2, color: Colors.white))
//                   : const Text('Withdraw Request',
//                       style: TextStyle(
//                           fontSize: 15, fontWeight: FontWeight.bold)),
//             ),
//           ),
//         ],
//       ),
//     );
//   }
//
//   Widget _typeOption(String value, String label) {
//     final selected = _accountType == value;
//     return Expanded(
//       child: GestureDetector(
//         onTap: () => setState(() => _accountType = value),
//         child: Container(
//           padding: const EdgeInsets.symmetric(vertical: 12),
//           decoration: BoxDecoration(
//             color: selected ? _kAccent.withOpacity(0.3) : _kField,
//             borderRadius: BorderRadius.circular(10),
//             border: Border.all(
//               color: selected ? _kAccent : Colors.transparent,
//               width: 1.5,
//             ),
//           ),
//           child: Center(
//             child: Text(label,
//                 style: TextStyle(
//                   color: selected ? Colors.white : Colors.white54,
//                   fontSize: 13,
//                   fontWeight: selected ? FontWeight.bold : FontWeight.normal,
//                 )),
//           ),
//         ),
//       ),
//     );
//   }
//
//   Widget _chip(String label, VoidCallback onTap) {
//     return GestureDetector(
//       onTap: onTap,
//       child: Container(
//         padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
//         decoration: BoxDecoration(
//           color: _kField,
//           borderRadius: BorderRadius.circular(20),
//           border: Border.all(color: _kAccent),
//         ),
//         child: Text(label,
//             style: const TextStyle(color: Colors.white70, fontSize: 12)),
//       ),
//     );
//   }
//
//   List<int> _quickAmounts(WithdrawConfig cfg) {
//     final min = cfg.minAmount;
//     return [min, min * 2, min * 5, min * 10]
//         .where((a) => a <= cfg.available && a <= cfg.maxAmount)
//         .toList();
//   }
//
//   Widget _noticeCard(WithdrawConfig cfg) {
//     final items = <(String, String)>[
//       ('⏱', 'সাধারণত ২৪-৪৮ ঘণ্টার মধ্যে পেমেন্ট সম্পন্ন হয়।'),
//       ('🔒', 'নম্বর ভুল দিলে টাকা ফেরত পাওয়া যাবে না — মিলিয়ে নিন।'),
//       ('↩️', 'রিকোয়েস্ট বাতিল হলে ${cfg.unitLabel} স্বয়ংক্রিয়ভাবে ফেরত যাবে।'),
//       ('🧾', 'পেমেন্ট হলে TrxID History ট্যাবে দেখতে পাবেন।'),
//     ];
//
//     return Container(
//       padding: const EdgeInsets.all(16),
//       decoration: BoxDecoration(
//         color: const Color(0xFF1A1035),
//         borderRadius: BorderRadius.circular(14),
//         border: Border.all(color: _kBorder),
//       ),
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           const Text('জেনে রাখুন',
//               style: TextStyle(
//                   color: Colors.white,
//                   fontSize: 14,
//                   fontWeight: FontWeight.bold)),
//           const SizedBox(height: 12),
//           for (final it in items)
//             Padding(
//               padding: const EdgeInsets.only(bottom: 10),
//               child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
//                 Text(it.$1, style: const TextStyle(fontSize: 14)),
//                 const SizedBox(width: 10),
//                 Expanded(
//                   child: Text(it.$2,
//                       style: const TextStyle(
//                           color: Colors.white54, fontSize: 12, height: 1.4)),
//                 ),
//               ]),
//             ),
//         ],
//       ),
//     );
//   }
// }
//
// // ── History tab ──────────────────────────────────────────────────────────────
//
// class WithdrawHistoryTab extends StatefulWidget {
//   const WithdrawHistoryTab({super.key});
//
//   @override
//   State<WithdrawHistoryTab> createState() => _WithdrawHistoryTabState();
// }
//
// class _WithdrawHistoryTabState extends State<WithdrawHistoryTab> {
//   List<WithdrawRequestModel> _items = [];
//   bool _loading = true;
//   String? _error;
//
//   @override
//   void initState() {
//     super.initState();
//     _load();
//   }
//
//   Future<void> _load() async {
//     try {
//       final items = await getIt<WalletApi>().getWithdrawals();
//       if (!mounted) return;
//       setState(() {
//         _items = items;
//         _loading = false;
//         _error = null;
//       });
//     } catch (e) {
//       if (!mounted) return;
//       setState(() {
//         _error = e is WithdrawException ? e.message : 'লোড করা যায়নি।';
//         _loading = false;
//       });
//     }
//   }
//
//   Future<void> _cancel(WithdrawRequestModel item) async {
//     final ok = await showDialog<bool>(
//       context: context,
//       builder: (ctx) => AlertDialog(
//         backgroundColor: _kCard,
//         shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
//         title: const Text('রিকোয়েস্ট বাতিল?',
//             style: TextStyle(color: Colors.white, fontSize: 16)),
//         content: const Text(
//           'বাতিল করলে ব্যালেন্স আপনার অ্যাকাউন্টে ফেরত যাবে।',
//           style: TextStyle(color: Colors.white54, fontSize: 13),
//         ),
//         actions: [
//           TextButton(
//             onPressed: () => Navigator.pop(ctx, false),
//             child: const Text('না', style: TextStyle(color: Colors.white54)),
//           ),
//           TextButton(
//             onPressed: () => Navigator.pop(ctx, true),
//             child: const Text('হ্যাঁ, বাতিল করুন',
//                 style: TextStyle(color: _kRed)),
//           ),
//         ],
//       ),
//     );
//     if (ok != true) return;
//
//     try {
//       await getIt<WalletApi>().cancelWithdrawal(item.id);
//       if (!mounted) return;
//       context.read<AuthBloc>().add(RefreshUserEvent());
//       _snack('রিকোয়েস্ট বাতিল হয়েছে, ব্যালেন্স ফেরত দেওয়া হয়েছে।', _kGreen);
//       await _load();
//     } catch (e) {
//       if (!mounted) return;
//       _snack(e is WithdrawException ? e.message : 'বাতিল করা যায়নি।', _kRed);
//     }
//   }
//
//   void _snack(String msg, Color color) {
//     ScaffoldMessenger.of(context).showSnackBar(SnackBar(
//       content: Text(msg),
//       backgroundColor: color,
//       behavior: SnackBarBehavior.floating,
//       shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
//     ));
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     if (_loading) {
//       return const Center(child: CircularProgressIndicator(color: _kGold));
//     }
//
//     if (_error != null) {
//       return Center(
//         child: Column(mainAxisSize: MainAxisSize.min, children: [
//           Text(_error!,
//               style: const TextStyle(color: Colors.white54, fontSize: 13)),
//           TextButton(
//             onPressed: _load,
//             child: const Text('আবার চেষ্টা করুন',
//                 style: TextStyle(color: _kGold)),
//           ),
//         ]),
//       );
//     }
//
//     if (_items.isEmpty) {
//       return RefreshIndicator(
//         color: _kGold,
//         backgroundColor: _kCard,
//         onRefresh: _load,
//         child: ListView(
//           children: const [
//             SizedBox(height: 120),
//             Icon(Icons.receipt_long_rounded, color: Colors.white12, size: 56),
//             SizedBox(height: 14),
//             Center(
//               child: Text('কোনো উইথড্র রিকোয়েস্ট নেই',
//                   style: TextStyle(color: Colors.white38, fontSize: 14)),
//             ),
//           ],
//         ),
//       );
//     }
//
//     return RefreshIndicator(
//       color: _kGold,
//       backgroundColor: _kCard,
//       onRefresh: _load,
//       child: ListView.builder(
//         padding: const EdgeInsets.all(16),
//         itemCount: _items.length,
//         itemBuilder: (ctx, i) {
//           final item = _items[i];
//           return WithdrawRequestTile(
//             item: item,
//             onCancel: item.canCancel ? () => _cancel(item) : null,
//             onCopyTrx: item.trxId == null
//                 ? null
//                 : () {
//                     Clipboard.setData(ClipboardData(text: item.trxId!));
//                     _snack('TrxID কপি হয়েছে', _kGreen);
//                   },
//           );
//         },
//       ),
//     );
//   }
// }
//
// // ── Helper ───────────────────────────────────────────────────────────────────
//
// String _fmt(int n) {
//   if (n >= 1000000) return '${(n / 1000000).toStringAsFixed(1)}M';
//   if (n >= 1000) return '${(n / 1000).toStringAsFixed(n % 1000 == 0 ? 0 : 1)}K';
//   return '$n';
// }
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/api/wallet_api.dart';
import '../../../core/di/injection.dart';
import '../../auth/bloc/auth_bloc.dart';
import '../models/withdraw_models.dart';
import '../widgets/withdraw_request_tile.dart';
import '../widgets/method_logo.dart';

const _kBg = Color(0xFF0F0A1A);
const _kCard = Color(0xFF1A0A2E);
const _kField = Color(0xFF2D1B4E);
const _kBorder = Color(0xFF2D1B4E);
const _kAccent = Color(0xFF6C3483);
const _kGold = Color(0xFFFFD700);
const _kGreen = Color(0xFF27AE60);
const _kRed = Color(0xFFE74C3C);

class WithdrawScreen extends StatefulWidget {
  const WithdrawScreen({super.key});

  @override
  State<WithdrawScreen> createState() => _WithdrawScreenState();
}

class _WithdrawScreenState extends State<WithdrawScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _kBg,
      appBar: AppBar(
        backgroundColor: _kBg,
        title: const Text('Withdraw'),
        bottom: TabBar(
          controller: _tabs,
          labelColor: _kGold,
          unselectedLabelColor: Colors.white38,
          indicatorColor: _kGold,
          tabs: const [
            Tab(text: '💸 Withdraw'),
            Tab(text: '🧾 History'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabs,
        children: [
          _WithdrawForm(onDone: () => _tabs.animateTo(1)),
          const WithdrawHistoryTab(),
        ],
      ),
    );
  }
}

// ── Withdraw form ────────────────────────────────────────────────────────────

class _WithdrawForm extends StatefulWidget {
  const _WithdrawForm({required this.onDone});

  final VoidCallback onDone;

  @override
  State<_WithdrawForm> createState() => _WithdrawFormState();
}

class _WithdrawFormState extends State<_WithdrawForm> {
  final _amountCtrl = TextEditingController();
  final _numberCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();

  WithdrawConfig? _config;
  bool _loading = true;
  bool _submitting = false;
  String? _loadError;
  String? _formError;

  String? _method;
  String _accountType = 'personal';

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    _numberCtrl.dispose();
    _nameCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _loadError = null;
    });
    try {
      final cfg = await getIt<WalletApi>().getWithdrawConfig();
      if (!mounted) return;
      setState(() {
        _config = cfg;
        _method ??= cfg.methods.isNotEmpty ? cfg.methods.first.key : null;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loadError = e is WithdrawException ? e.message : 'লোড করা যায়নি।';
        _loading = false;
      });
    }
  }

  int get _amount => int.tryParse(_amountCtrl.text.trim()) ?? 0;

  double get _bdtPreview => _config == null ? 0 : _config!.toBdt(_amount);

  /// সাবমিটের আগে ক্লায়েন্ট-সাইড চেক — সার্ভারও একই নিয়ম আবার যাচাই করে
  String? _validate() {
    final cfg = _config;
    if (cfg == null) return null;

    if (_method == null) return 'পেমেন্ট মেথড সিলেক্ট করুন।';
    if (_amount <= 0) return 'অ্যামাউন্ট লিখুন।';
    if (_amount < cfg.minAmount) {
      return 'সর্বনিম্ন ${_fmt(cfg.minAmount)} ${cfg.unitLabel} উইথড্র করা যাবে।';
    }
    if (_amount > cfg.maxAmount) {
      return 'একবারে সর্বোচ্চ ${_fmt(cfg.maxAmount)} ${cfg.unitLabel} উইথড্র করা যাবে।';
    }
    if (_amount > cfg.available) return 'আপনার পর্যাপ্ত ব্যালেন্স নেই।';

    return BdNumber.validate(_numberCtrl.text);
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();

    final error = _validate();
    if (error != null) {
      setState(() => _formError = error);
      return;
    }

    final confirmed = await _showConfirmSheet();
    if (confirmed != true) return;

    setState(() {
      _submitting = true;
      _formError = null;
    });

    try {
      await getIt<WalletApi>().requestWithdrawal(
        amount: _amount,
        method: _method!,
        accountNumber: BdNumber.normalize(_numberCtrl.text),
        accountType: _accountType,
        holderName: _nameCtrl.text,
      );
      if (!mounted) return;

      // ব্যালেন্স কেটে গেছে — প্রোফাইল/ওয়ালেট সিঙ্ক করি
      context.read<AuthBloc>().add(RefreshUserEvent());

      _amountCtrl.clear();
      _numberCtrl.clear();
      _nameCtrl.clear();

      await _showSuccessDialog();
      if (!mounted) return;

      await _load(); // hasPending আপডেট হবে
      widget.onDone();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _formError = e is WithdrawException ? e.message : 'রিকোয়েস্ট পাঠানো যায়নি।';
      });
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<bool?> _showConfirmSheet() {
    final cfg = _config!;
    final method = cfg.methods.firstWhere((m) => m.key == _method);
    final number = BdNumber.normalize(_numberCtrl.text);

    return showModalBottomSheet<bool>(
      context: context,
      backgroundColor: _kCard,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 20,
          bottom: 20 + MediaQuery.of(ctx).viewInsets.bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Center(
              child: Text('রিকোয়েস্ট নিশ্চিত করুন',
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold)),
            ),
            const SizedBox(height: 18),
            _confirmRow('অ্যামাউন্ট',
                '${_fmt(_amount)} ${cfg.emoji}'),
            _confirmRow('আপনি পাবেন', '৳${_bdtPreview.toStringAsFixed(2)}',
                highlight: true),
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('মেথড',
                      style: TextStyle(color: Colors.white54, fontSize: 13)),
                  Row(children: [
                    MethodLogo(methodKey: method.key, size: 18),
                    const SizedBox(width: 6),
                    Text(method.label,
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.bold)),
                  ]),
                ],
              ),
            ),
            _confirmRow('নম্বর', number),
            _confirmRow('অ্যাকাউন্ট টাইপ',
                _accountType == 'agent' ? 'Agent' : 'Personal'),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFF3A2A0A),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: _kGold.withOpacity(0.25)),
              ),
              child: const Row(children: [
                Icon(Icons.info_outline_rounded, color: _kGold, size: 18),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'নম্বর ভুল হলে টাকা ফেরত পাওয়া যাবে না। ভালো করে মিলিয়ে নিন।',
                    style: TextStyle(color: Colors.white70, fontSize: 12),
                  ),
                ),
              ]),
            ),
            const SizedBox(height: 18),
            Row(children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white70,
                    side: const BorderSide(color: _kAccent),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Text('বাতিল'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(ctx, true),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _kGreen,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Text('কনফার্ম',
                      style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ),
            ]),
          ],
        ),
      ),
    );
  }

  Widget _confirmRow(String label, String value, {bool highlight = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label,
              style: const TextStyle(color: Colors.white54, fontSize: 13)),
          Text(value,
              style: TextStyle(
                color: highlight ? _kGreen : Colors.white,
                fontSize: highlight ? 16 : 14,
                fontWeight: FontWeight.bold,
              )),
        ],
      ),
    );
  }

  Future<void> _showSuccessDialog() {
    return showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: _kCard,
        shape:
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.check_circle_rounded, color: _kGreen, size: 56),
            const SizedBox(height: 14),
            const Text('রিকোয়েস্ট জমা হয়েছে',
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            const Text(
              'অ্যাডমিন অ্যাপ্রুভ করার পর আপনার নম্বরে টাকা পাঠানো হবে। '
                  'স্ট্যাটাস History ট্যাবে দেখতে পারবেন।',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white54, fontSize: 13),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('ঠিক আছে', style: TextStyle(color: _kGold)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator(color: _kGold));
    }

    if (_loadError != null) {
      return Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.wifi_off_rounded, color: Colors.white24, size: 48),
          const SizedBox(height: 12),
          Text(_loadError!,
              style: const TextStyle(color: Colors.white54, fontSize: 13)),
          const SizedBox(height: 12),
          TextButton(
            onPressed: _load,
            child: const Text('আবার চেষ্টা করুন',
                style: TextStyle(color: _kGold)),
          ),
        ]),
      );
    }

    final cfg = _config!;

    return RefreshIndicator(
      color: _kGold,
      backgroundColor: _kCard,
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _balanceCard(cfg),
          const SizedBox(height: 16),
          if (cfg.hasPending) _pendingBanner() else _form(cfg),
          const SizedBox(height: 24),
          _noticeCard(cfg),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  // ── Sections ──────────────────────────────────────────────────────────────

  Widget _balanceCard(WithdrawConfig cfg) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF2D1B4E), Color(0xFF1A0A2E)],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _kAccent),
      ),
      child: Column(children: [
        Text('${cfg.emoji} Withdrawable ${cfg.unitLabel}',
            style: const TextStyle(color: Colors.white70, fontSize: 13)),
        const SizedBox(height: 8),
        Text(
          _fmt(cfg.available),
          style: const TextStyle(
            color: Color(0xFF3498DB),
            fontSize: 40,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          '≈ ৳${cfg.toBdt(cfg.available).toStringAsFixed(2)}',
          style: const TextStyle(color: Colors.white54, fontSize: 13),
        ),
        const SizedBox(height: 2),
        Text(
          '1000 ${cfg.emoji} = ৳${(cfg.rateBdt * 1000).toStringAsFixed(2)}',
          style: const TextStyle(color: Colors.white24, fontSize: 11),
        ),
      ]),
    );
  }

  Widget _pendingBanner() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFF3A2A0A),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _kGold.withOpacity(0.3)),
      ),
      child: Column(children: [
        const Icon(Icons.hourglass_top_rounded, color: _kGold, size: 34),
        const SizedBox(height: 10),
        const Text('একটি রিকোয়েস্ট প্রসেসিং-এ আছে',
            style: TextStyle(
                color: Colors.white,
                fontSize: 15,
                fontWeight: FontWeight.bold)),
        const SizedBox(height: 6),
        const Text(
          'আগের রিকোয়েস্টটি সম্পন্ন হলে নতুন উইথড্র করতে পারবেন।',
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.white54, fontSize: 12),
        ),
        const SizedBox(height: 12),
        TextButton(
          onPressed: widget.onDone,
          child: const Text('History দেখুন', style: TextStyle(color: _kGold)),
        ),
      ]),
    );
  }

  Widget _form(WithdrawConfig cfg) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: _kCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _kBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('পেমেন্ট মেথড',
              style: TextStyle(color: Colors.white54, fontSize: 12)),
          const SizedBox(height: 10),
          Row(
            children: cfg.methods.map((m) {
              final selected = m.key == _method;
              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: GestureDetector(
                    onTap: () => setState(() {
                      _method = m.key;
                      _formError = null;
                    }),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 150),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      decoration: BoxDecoration(
                        color: selected
                            ? Colors.white.withOpacity(0.08)
                            : _kField,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: selected ? m.color : Colors.transparent,
                          width: 1.5,
                        ),
                      ),
                      child: Column(children: [
                        // ── লোগো — না পাওয়া গেলে জেনেরিক ওয়ালেট আইকনে fallback ──
                        MethodLogo(
                          methodKey: m.key,
                          size: 36,
                          fallbackColor: selected ? m.color : Colors.white38,
                        ),
                        const SizedBox(height: 6),
                        Text(m.label,
                            style: TextStyle(
                              color: selected ? Colors.white : Colors.white54,
                              fontSize: 12,
                              fontWeight:
                              selected ? FontWeight.bold : FontWeight.normal,
                            )),
                      ]),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),

          const SizedBox(height: 18),

          // ── Amount ──────────────────────────────────────────────────────
          Text('${cfg.unitLabel} to withdraw',
              style: const TextStyle(color: Colors.white54, fontSize: 12)),
          const SizedBox(height: 6),
          TextField(
            controller: _amountCtrl,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            style: const TextStyle(color: Colors.white, fontSize: 16),
            onChanged: (_) => setState(() => _formError = null),
            decoration: InputDecoration(
              hintText: 'সর্বনিম্ন ${_fmt(cfg.minAmount)}',
              hintStyle: const TextStyle(color: Colors.white24),
              filled: true,
              fillColor: _kField,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide.none,
              ),
              suffixText: cfg.emoji,
              suffixStyle: const TextStyle(fontSize: 16),
            ),
          ),

          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ..._quickAmounts(cfg).map((amt) => _chip(
                '${_fmt(amt)} ${cfg.emoji}',
                    () => setState(() {
                  _amountCtrl.text = amt.toString();
                  _formError = null;
                }),
              )),
              if (cfg.available >= cfg.minAmount)
                _chip('All', () => setState(() {
                  _amountCtrl.text = cfg.available.toString();
                  _formError = null;
                })),
            ],
          ),

          if (_amount > 0) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFF1A3A2A),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: _kGreen.withOpacity(0.3)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text('আপনি পাবেন: ',
                      style: TextStyle(color: Colors.white54, fontSize: 13)),
                  Text('৳${_bdtPreview.toStringAsFixed(2)}',
                      style: const TextStyle(
                          color: _kGreen,
                          fontSize: 16,
                          fontWeight: FontWeight.bold)),
                ],
              ),
            ),
          ],

          const SizedBox(height: 18),

          // ── Number ──────────────────────────────────────────────────────
          const Text('মোবাইল নম্বর',
              style: TextStyle(color: Colors.white54, fontSize: 12)),
          const SizedBox(height: 6),
          TextField(
            controller: _numberCtrl,
            keyboardType: TextInputType.phone,
            maxLength: 14,
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[0-9+]')),
            ],
            style: const TextStyle(color: Colors.white, fontSize: 16),
            onChanged: (_) => setState(() => _formError = null),
            decoration: InputDecoration(
              counterText: '',
              hintText: '017XXXXXXXX',
              hintStyle: const TextStyle(color: Colors.white24),
              filled: true,
              fillColor: _kField,
              prefixIcon:
              const Icon(Icons.phone_android_rounded, color: Colors.white38),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide.none,
              ),
            ),
          ),

          const SizedBox(height: 14),

          // ── Account type ────────────────────────────────────────────────
          const Text('অ্যাকাউন্ট টাইপ',
              style: TextStyle(color: Colors.white54, fontSize: 12)),
          const SizedBox(height: 8),
          Row(
            children: [
              _typeOption('personal', 'Personal'),
              const SizedBox(width: 10),
              _typeOption('agent', 'Agent'),
            ],
          ),

          const SizedBox(height: 14),

          // ── Holder name (optional) ──────────────────────────────────────
          const Text('অ্যাকাউন্ট হোল্ডারের নাম (ঐচ্ছিক)',
              style: TextStyle(color: Colors.white54, fontSize: 12)),
          const SizedBox(height: 6),
          TextField(
            controller: _nameCtrl,
            textCapitalization: TextCapitalization.words,
            maxLength: 100,
            style: const TextStyle(color: Colors.white, fontSize: 15),
            decoration: InputDecoration(
              counterText: '',
              hintText: 'Your Name',
              hintStyle: const TextStyle(color: Colors.white24),
              filled: true,
              fillColor: _kField,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide.none,
              ),
            ),
          ),

          if (_formError != null) ...[
            const SizedBox(height: 10),
            Row(children: [
              const Icon(Icons.error_outline_rounded, color: _kRed, size: 16),
              const SizedBox(width: 6),
              Expanded(
                child: Text(_formError!,
                    style: const TextStyle(color: _kRed, fontSize: 12)),
              ),
            ]),
          ],

          const SizedBox(height: 18),

          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton(
              onPressed: _submitting ? null : _submit,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF9B59B6),
                disabledBackgroundColor: const Color(0xFF9B59B6).withOpacity(0.4),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              child: _submitting
                  ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                      strokeWidth: 2, color: Colors.white))
                  : const Text('Withdraw Request',
                  style: TextStyle(
                      fontSize: 15, fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _typeOption(String value, String label) {
    final selected = _accountType == value;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _accountType = value),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: selected ? _kAccent.withOpacity(0.3) : _kField,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: selected ? _kAccent : Colors.transparent,
              width: 1.5,
            ),
          ),
          child: Center(
            child: Text(label,
                style: TextStyle(
                  color: selected ? Colors.white : Colors.white54,
                  fontSize: 13,
                  fontWeight: selected ? FontWeight.bold : FontWeight.normal,
                )),
          ),
        ),
      ),
    );
  }

  Widget _chip(String label, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: _kField,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: _kAccent),
        ),
        child: Text(label,
            style: const TextStyle(color: Colors.white70, fontSize: 12)),
      ),
    );
  }

  List<int> _quickAmounts(WithdrawConfig cfg) {
    final min = cfg.minAmount;
    return [min, min * 2, min * 5, min * 10]
        .where((a) => a <= cfg.available && a <= cfg.maxAmount)
        .toList();
  }

  Widget _noticeCard(WithdrawConfig cfg) {
    final items = <(String, String)>[
      ('⏱', 'সাধারণত ২৪-৪৮ ঘণ্টার মধ্যে পেমেন্ট সম্পন্ন হয়।'),
      ('🔒', 'নম্বর ভুল দিলে টাকা ফেরত পাওয়া যাবে না — মিলিয়ে নিন।'),
      ('↩️', 'রিকোয়েস্ট বাতিল হলে ${cfg.unitLabel} স্বয়ংক্রিয়ভাবে ফেরত যাবে।'),
      ('🧾', 'পেমেন্ট হলে TrxID History ট্যাবে দেখতে পাবেন।'),
    ];

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1A1035),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _kBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('জেনে রাখুন',
              style: TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          for (final it in items)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(it.$1, style: const TextStyle(fontSize: 14)),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(it.$2,
                      style: const TextStyle(
                          color: Colors.white54, fontSize: 12, height: 1.4)),
                ),
              ]),
            ),
        ],
      ),
    );
  }
}

// ── History tab ──────────────────────────────────────────────────────────────

class WithdrawHistoryTab extends StatefulWidget {
  const WithdrawHistoryTab({super.key});

  @override
  State<WithdrawHistoryTab> createState() => _WithdrawHistoryTabState();
}

class _WithdrawHistoryTabState extends State<WithdrawHistoryTab> {
  List<WithdrawRequestModel> _items = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final items = await getIt<WalletApi>().getWithdrawals();
      if (!mounted) return;
      setState(() {
        _items = items;
        _loading = false;
        _error = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e is WithdrawException ? e.message : 'লোড করা যায়নি।';
        _loading = false;
      });
    }
  }

  Future<void> _cancel(WithdrawRequestModel item) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: _kCard,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('রিকোয়েস্ট বাতিল?',
            style: TextStyle(color: Colors.white, fontSize: 16)),
        content: const Text(
          'বাতিল করলে ব্যালেন্স আপনার অ্যাকাউন্টে ফেরত যাবে।',
          style: TextStyle(color: Colors.white54, fontSize: 13),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('না', style: TextStyle(color: Colors.white54)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('হ্যাঁ, বাতিল করুন',
                style: TextStyle(color: _kRed)),
          ),
        ],
      ),
    );
    if (ok != true) return;

    try {
      await getIt<WalletApi>().cancelWithdrawal(item.id);
      if (!mounted) return;
      context.read<AuthBloc>().add(RefreshUserEvent());
      _snack('রিকোয়েস্ট বাতিল হয়েছে, ব্যালেন্স ফেরত দেওয়া হয়েছে।', _kGreen);
      await _load();
    } catch (e) {
      if (!mounted) return;
      _snack(e is WithdrawException ? e.message : 'বাতিল করা যায়নি।', _kRed);
    }
  }

  void _snack(String msg, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: color,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    ));
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator(color: _kGold));
    }

    if (_error != null) {
      return Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(_error!,
              style: const TextStyle(color: Colors.white54, fontSize: 13)),
          TextButton(
            onPressed: _load,
            child: const Text('আবার চেষ্টা করুন',
                style: TextStyle(color: _kGold)),
          ),
        ]),
      );
    }

    if (_items.isEmpty) {
      return RefreshIndicator(
        color: _kGold,
        backgroundColor: _kCard,
        onRefresh: _load,
        child: ListView(
          children: const [
            SizedBox(height: 120),
            Icon(Icons.receipt_long_rounded, color: Colors.white12, size: 56),
            SizedBox(height: 14),
            Center(
              child: Text('কোনো উইথড্র রিকোয়েস্ট নেই',
                  style: TextStyle(color: Colors.white38, fontSize: 14)),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      color: _kGold,
      backgroundColor: _kCard,
      onRefresh: _load,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _items.length,
        itemBuilder: (ctx, i) {
          final item = _items[i];
          return WithdrawRequestTile(
            item: item,
            onCancel: item.canCancel ? () => _cancel(item) : null,
            onCopyTrx: item.trxId == null
                ? null
                : () {
              Clipboard.setData(ClipboardData(text: item.trxId!));
              _snack('TrxID কপি হয়েছে', _kGreen);
            },
          );
        },
      ),
    );
  }
}

// ── Helper ───────────────────────────────────────────────────────────────────

String _fmt(int n) {
  if (n >= 1000000) return '${(n / 1000000).toStringAsFixed(1)}M';
  if (n >= 1000) return '${(n / 1000).toStringAsFixed(n % 1000 == 0 ? 0 : 1)}K';
  return '$n';
}
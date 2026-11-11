/// Ngân hàng nhận chuyển khoản qua VietQR: tên ngắn và mã BIN của NAPAS.
/// Giữ cùng danh sách với `backend/src/settings/banks.ts`.
class VietQrBank {
  const VietQrBank(this.bin, this.name);
  final String bin;
  final String name;
}

const vietQrBanks = <VietQrBank>[
  VietQrBank('970436', 'Vietcombank'),
  VietQrBank('970415', 'VietinBank'),
  VietQrBank('970418', 'BIDV'),
  VietQrBank('970405', 'Agribank'),
  VietQrBank('970407', 'Techcombank'),
  VietQrBank('970422', 'MB Bank'),
  VietQrBank('970416', 'ACB'),
  VietQrBank('970432', 'VPBank'),
  VietQrBank('970403', 'Sacombank'),
  VietQrBank('970423', 'TPBank'),
  VietQrBank('970441', 'VIB'),
  VietQrBank('970437', 'HDBank'),
  VietQrBank('970443', 'SHB'),
  VietQrBank('970448', 'OCB'),
  VietQrBank('970426', 'MSB'),
  VietQrBank('970440', 'SeABank'),
  VietQrBank('970431', 'Eximbank'),
  VietQrBank('970449', 'LPBank'),
  VietQrBank('970428', 'Nam A Bank'),
  VietQrBank('970409', 'Bac A Bank'),
];

String? vietQrBankName(String bin) {
  for (final bank in vietQrBanks) {
    if (bank.bin == bin) return bank.name;
  }
  return null;
}

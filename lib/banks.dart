import 'package:flutter/material.dart';

class BankInfo {
  final String id;
  final String name;
  final Color color;
  final String short;
  const BankInfo(this.id, this.name, this.color, this.short);
}

const banks = <BankInfo>[
  BankInfo('melli', 'بانک ملی ایران', Color(0xFFD6A83F), 'ملی'),
  BankInfo('mellat', 'بانک ملت', Color(0xFFCE2635), 'ملت'),
  BankInfo('saderat', 'بانک صادرات ایران', Color(0xFF1976B9), 'صادرات'),
  BankInfo('tejarat', 'بانک تجارت', Color(0xFF16845B), 'تجارت'),
  BankInfo('sepah', 'بانک سپه', Color(0xFF386B9E), 'سپه'),
  BankInfo('keshavarzi', 'بانک کشاورزی', Color(0xFF4C8B45), 'کشاورزی'),
  BankInfo('refah', 'بانک رفاه کارگران', Color(0xFF1675A8), 'رفاه'),
  BankInfo('maskan', 'بانک مسکن', Color(0xFF2D805D), 'مسکن'),
  BankInfo('parsian', 'بانک پارسیان', Color(0xFF9B793E), 'پارسیان'),
  BankInfo('pasargad', 'بانک پاسارگاد', Color(0xFF263F70), 'پاسارگاد'),
  BankInfo('saman', 'بانک سامان', Color(0xFF1687B8), 'سامان'),
  BankInfo('shahr', 'بانک شهر', Color(0xFF286A9A), 'شهر'),
  BankInfo('eghtesad', 'بانک اقتصاد نوین', Color(0xFF8A315B), 'اقتصاد نوین'),
  BankInfo('ayandeh', 'بانک آینده', Color(0xFF3D4B8F), 'آینده'),
  BankInfo('karafarin', 'بانک کارآفرین', Color(0xFF4B6D87), 'کارآفرین'),
  BankInfo('sina', 'بانک سینا', Color(0xFF245A9B), 'سینا'),
  BankInfo('day', 'بانک دی', Color(0xFF347F9C), 'دی'),
  BankInfo('iran_zamin', 'بانک ایران زمین', Color(0xFF287C70), 'ایران زمین'),
  BankInfo('hekmat', 'بانک حکمت ایرانیان', Color(0xFF5C6D8C), 'حکمت'),
  BankInfo('gardeshgari', 'بانک گردشگری', Color(0xFF9C6C31), 'گردشگری'),
  BankInfo('post', 'پست بانک ایران', Color(0xFF4A8B62), 'پست'),
  BankInfo('mehr', 'بانک قرض‌الحسنه مهر ایران', Color(0xFF2E8C78), 'مهر'),
  BankInfo('resalat', 'بانک قرض‌الحسنه رسالت', Color(0xFF4784A5), 'رسالت'),
  BankInfo('tosee', 'مؤسسه اعتباری ملل', Color(0xFF7B5AA6), 'ملل'),
  BankInfo('other', 'سایر بانک‌ها', Color(0xFF7B8494), 'بانک'),
];

BankInfo bankById(String id) =>
    banks.firstWhere((b) => b.id == id, orElse: () => banks.last);

class EmailValidator {
  static const Set<String> _blockedDomains = {
    'example.com',
    'example.org',
    'example.net',
    'test.com',
    'testing.com',
    'mailinator.com',
    'tempmail.com',
    '10minutemail.com',
    'guerrillamail.com',
    'yopmail.com',
    'trashmail.com',
    'fakeinbox.com',
    'dispostable.com',
    'sharklasers.com',
    'asdf.com',
    'qwerty.com',
    'aaa.com',
    'xyz.com',
  };

  static const Map<String, String> _commonTypos = {
    'gamil.com': 'gmail.com',
    'gmial.com': 'gmail.com',
    'gnail.com': 'gmail.com',
    'gmail.co': 'gmail.com',
    'gmail.con': 'gmail.com',
    'yaho.com': 'yahoo.com',
    'yahoo.con': 'yahoo.com',
    'outlok.com': 'outlook.com',
    'hotnail.com': 'hotmail.com',
  };

  /// Mengembalikan pesan error jika tidak valid, atau null jika email valid
  static String? validate(String? rawValue) {
    final email = (rawValue ?? '').trim().toLowerCase();

    if (email.isEmpty) {
      return 'Alamat email wajib diisi.';
    }

    // Format RFC standar dengan TLD minimal 2 huruf
    final emailRegex = RegExp(
      r'^[a-z0-9._%+-]+@[a-z0-9.-]+\.[a-z]{2,}$',
    );
    if (!emailRegex.hasMatch(email) || email.contains('..')) {
      return 'Format email tidak valid (contoh: nama@gmail.com).';
    }

    final parts = email.split('@');
    if (parts.length != 2) {
      return 'Format alamat email tidak valid.';
    }

    final localPart = parts[0];
    final domain = parts[1];

    if (localPart.length < 3) {
      return 'Nama pengguna email minimal 3 karakter.';
    }

    // Tolak nama email yang hanya berisi satu huruf berulang (misal: aaaa@gmail.com)
    if (RegExp(r'^(.)\1+$').hasMatch(localPart)) {
      return 'Gunakan alamat email asli Anda, bukan karakter berulang.';
    }

    // Deteksi salah ketik domain populer
    if (_commonTypos.containsKey(domain)) {
      return 'Mungkin maksud Anda $localPart@${_commonTypos[domain]}?';
    }

    // Tolak domain palsu / disposable email
    if (_blockedDomains.contains(domain)) {
      return 'Domain email sementara atau contoh tidak diizinkan.';
    }

    // Pastikan nama domain di depan TLD tidak asal-asalan (minimal 2 karakter & bukan huruf berulang)
    final domainName = domain.split('.').first;
    if (domainName.length < 2 || RegExp(r'^(.)\1+$').hasMatch(domainName)) {
      return 'Domain email tidak valid. Gunakan penyedia email resmi.';
    }

    return null;
  }
}
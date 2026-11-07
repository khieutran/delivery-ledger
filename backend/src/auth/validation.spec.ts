type ValidationFunctions = {
  validatePassword: (next: string, current: string, phone: string) => string | null;
  normalizePhone: (phone: string) => string;
  generateTemporaryPassword: () => string;
};

function validationFunctions(): ValidationFunctions {
  return jest.requireActual<ValidationFunctions>('./validation');
}

describe('auth input helpers', () => {
  it('requires eight characters and a password different from the old one and phone', () => {
    const { validatePassword } = validationFunctions();
    expect(validatePassword('Short7', 'OldPass@1', '0900000001')).toMatch(/8/);
    expect(validatePassword('OldPass@1', 'OldPass@1', '0900000001')).toMatch(/mật khẩu hiện tại/i);
    expect(validatePassword('0900000001', 'OldPass@1', '0900000001')).toMatch(/số điện thoại/i);
    expect(validatePassword('NewPass@1', 'OldPass@1', '0900000001')).toBeNull();
  });

  it('removes spaces and dashes from phone numbers before comparison', () => {
    const { normalizePhone } = validationFunctions();
    expect(normalizePhone(' 090 000-0001 ')).toBe('0900000001');
    expect(normalizePhone('0900000001')).toBe('0900000001');
  });

  it('generates distinct 12-character temporary passwords that satisfy validation', () => {
    const { generateTemporaryPassword, validatePassword } = validationFunctions();
    const generated = Array.from({ length: 20 }, () => generateTemporaryPassword());
    expect(new Set(generated).size).toBe(generated.length);
    for (const password of generated) {
      expect(password).toHaveLength(12);
      expect(password).not.toMatch(/[0O1Il]/);
      expect(validatePassword(password, 'OldPass@1', '0900000001')).toBeNull();
    }
  });
});

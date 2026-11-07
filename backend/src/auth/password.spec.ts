type PasswordFunctions = {
  hashPassword: (password: string) => Promise<string>;
  verifyPassword: (password: string, hash: string) => Promise<boolean>;
};

function passwordFunctions(): PasswordFunctions {
  return jest.requireActual<PasswordFunctions>('./password');
}

describe('password hashing', () => {
  it('verifies the right password and rejects a wrong one', async () => {
    const { hashPassword, verifyPassword } = passwordFunctions();
    const hash = await hashPassword('Example@123');
    expect(hash).toMatch(/^scrypt\$32768\$8\$1\$[0-9a-f]{32}\$[0-9a-f]+$/);
    expect(hash).not.toContain('Example@123');
    await expect(verifyPassword('Example@123', hash)).resolves.toBe(true);
    await expect(verifyPassword('Wrong@123', hash)).resolves.toBe(false);
  });

  it('uses a different random salt for each hash', async () => {
    const { hashPassword } = passwordFunctions();
    const first = await hashPassword('Example@123');
    const second = await hashPassword('Example@123');
    expect(first).not.toBe(second);
  });

  it.each(['', 'not-a-hash', 'scrypt$32768$8$1$broken$hex'])
  ('treats malformed hash %j as nonmatching', async (malformed) => {
    const { verifyPassword } = passwordFunctions();
    await expect(verifyPassword('Example@123', malformed)).resolves.toBe(false);
  });
});

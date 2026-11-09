// Test e2e đụng DB và tiến trình máy chủ thật: cho chạy lại một lần nếu hỏng vì kết nối lỗi thoáng qua,
// và in lỗi lần đầu để không giấu lỗi thật.
if (/\.e2e-spec\.ts$/.test(expect.getState().testPath ?? '')) {
  jest.retryTimes(1, { logErrorsBeforeRetry: true });
}

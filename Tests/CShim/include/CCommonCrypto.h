#ifndef C_COMMON_CRYPTO_H
#define C_COMMON_CRYPTO_H
#include <stdint.h>
#include <stddef.h>

typedef uint32_t CCOperation;
typedef uint32_t CCAlgorithm;
typedef uint32_t CCOptions;
typedef int32_t CCCryptorStatus;
typedef uint32_t CC_LONG;

#define kCCEncrypt 0
#define kCCDecrypt 1
#define kCCAlgorithmAES 0
#define kCCOptionPKCS7Padding 1
#define kCCOptionECBMode 2
#define kCCSuccess 0
#define kCCBlockSizeAES128 16
#define CC_MD5_DIGEST_LENGTH 16

CCCryptorStatus CCCrypt(CCOperation op, CCAlgorithm alg, CCOptions options,
                        const void *key, size_t keyLength,
                        const void *iv,
                        const void *dataIn, size_t dataInLength,
                        void *dataOut, size_t dataOutAvailable,
                        size_t *dataOutMoved);

unsigned char *CC_MD5(const void *data, CC_LONG len, unsigned char *md);
#endif

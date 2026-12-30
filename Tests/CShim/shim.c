#include "CCommonCrypto.h"
#include <string.h>
#include <openssl/evp.h>

CCCryptorStatus CCCrypt(CCOperation op, CCAlgorithm alg, CCOptions options,
                        const void *key, size_t keyLength, const void *iv,
                        const void *dataIn, size_t dataInLength,
                        void *dataOut, size_t dataOutAvailable,
                        size_t *dataOutMoved) {
    if (alg != kCCAlgorithmAES || keyLength != 16) return -1;
    const EVP_CIPHER *cipher = (options & kCCOptionECBMode) ? EVP_aes_128_ecb() : EVP_aes_128_cbc();
    EVP_CIPHER_CTX *ctx = EVP_CIPHER_CTX_new();
    if (!ctx) return -1;
    int ok = 1;
    int mode = (op == kCCEncrypt) ? 1 : 0;
    if (!EVP_CipherInit_ex(ctx, cipher, NULL, (const unsigned char *)key,
                           (options & kCCOptionECBMode) ? NULL : (const unsigned char *)iv, mode)) ok = 0;
    int padding = (options & kCCOptionPKCS7Padding) ? 1 : 0;
    if (ok) EVP_CIPHER_CTX_set_padding(ctx, padding);
    int outl = 0, finl = 0;
    if (ok && !EVP_CipherUpdate(ctx, (unsigned char *)dataOut, &outl,
                                (const unsigned char *)dataIn, (int)dataInLength)) ok = 0;
    if (ok && !EVP_CipherFinal_ex(ctx, (unsigned char *)dataOut + outl, &finl)) ok = 0;
    EVP_CIPHER_CTX_free(ctx);
    if (!ok) return -1;
    if (dataOutMoved) *dataOutMoved = (size_t)(outl + finl);
    return kCCSuccess;
}

unsigned char *CC_MD5(const void *data, CC_LONG len, unsigned char *md) {
    unsigned int outlen = 0;
    if (!EVP_Digest(data, (size_t)len, md, &outlen, EVP_md5(), NULL)) return NULL;
    return md;
}

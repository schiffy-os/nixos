#pragma once
#include <openssl/crypto.h>
#include <openssl/evp.h>
#include <openssl/pem.h>
#include <openssl/x509.h>
#include <signal.h>
#include <stdbool.h>
#include <stdlib.h>
#include <unistd.h>

typedef struct SecureBootPrivateKeyStorage {
    EVP_PKEY *key;
} SecureBootPrivateKeyStorage;

typedef struct SecureBootCertificateStorage {
    X509 *certificate;
    char fingerprint[96];
} SecureBootCertificateStorage;

static inline bool secureBootVerificationDeadline(int seconds) {
    if (signal(SIGALRM, SIG_DFL) == SIG_ERR) return false;
    sigset_t deadline;
    sigemptyset(&deadline);
    sigaddset(&deadline, SIGALRM);
    if (sigprocmask(SIG_UNBLOCK, &deadline, NULL) != 0) return false;
    alarm((unsigned int)seconds);
    return true;
}

static inline void secureBootVerificationFinished(void) {
    alarm(0);
}

static inline void secureBootPrivateKeyRelease(SecureBootPrivateKeyStorage *key) {
    if (!key) return;
    EVP_PKEY_free(key->key);
    free(key);
}

static inline SecureBootPrivateKeyStorage *secureBootPrivateKeyRead(const unsigned char *raw, int rawLength) {
    if (!raw || rawLength <= 0) return NULL;
    BIO *input = BIO_new_mem_buf(raw, rawLength);
    if (!input) return NULL;
    // An explicit empty password prevents OpenSSL from prompting on encrypted keys.
    EVP_PKEY *parsed = PEM_read_bio_PrivateKey(input, NULL, NULL, (void *)"");
    BIO_free(input);
    if (!parsed) {
        input = BIO_new_mem_buf(raw, rawLength);
        if (!input) return NULL;
        parsed = d2i_PrivateKey_bio(input, NULL);
        BIO_free(input);
    }
    if (!parsed) return NULL;
    SecureBootPrivateKeyStorage *key = (SecureBootPrivateKeyStorage *)malloc(sizeof(*key));
    if (!key) {
        EVP_PKEY_free(parsed);
        return NULL;
    }
    key->key = parsed;
    return key;
}

static inline bool secureBootPrivateKeyValid(SecureBootPrivateKeyStorage *key) {
    if (!key) return false;
    EVP_PKEY_CTX *context = EVP_PKEY_CTX_new(key->key, NULL);
    if (!context) return false;
    bool valid = EVP_PKEY_check(context) == 1;
    EVP_PKEY_CTX_free(context);
    return valid;
}

static inline void secureBootCertificateRelease(SecureBootCertificateStorage *certificate) {
    if (!certificate) return;
    X509_free(certificate->certificate);
    free(certificate);
}

static inline SecureBootCertificateStorage *secureBootCertificateRead(const unsigned char *raw, int rawLength) {
    if (!raw || rawLength <= 0) return NULL;
    BIO *input = BIO_new_mem_buf(raw, rawLength);
    if (!input) return NULL;
    X509 *parsed = PEM_read_bio_X509(input, NULL, NULL, NULL);
    BIO_free(input);
    if (!parsed) {
        input = BIO_new_mem_buf(raw, rawLength);
        if (!input) return NULL;
        parsed = d2i_X509_bio(input, NULL);
        BIO_free(input);
    }
    if (!parsed) return NULL;
    SecureBootCertificateStorage *certificate = (SecureBootCertificateStorage *)malloc(sizeof(*certificate));
    if (!certificate) {
        X509_free(parsed);
        return NULL;
    }
    certificate->certificate = parsed;
    return certificate;
}

static inline bool secureBootKeyMatches(SecureBootPrivateKeyStorage *key, SecureBootCertificateStorage *certificate) {
    if (!key || !certificate) return false;
    EVP_PKEY *publicKey = X509_get_pubkey(certificate->certificate);
    if (!publicKey) return false;
    bool matches = EVP_PKEY_eq(key->key, publicKey) == 1;
    EVP_PKEY_free(publicKey);
    return matches;
}

static inline const char *secureBootCertificateFingerprint(SecureBootCertificateStorage *certificate) {
    if (!certificate) return NULL;
    unsigned char digest[32];
    unsigned int length = 0;
    if (X509_digest(certificate->certificate, EVP_sha256(), digest, &length) != 1 || length != sizeof(digest)) return NULL;
    if (!OPENSSL_buf2hexstr_ex(certificate->fingerprint, sizeof(certificate->fingerprint), NULL,
            digest, sizeof(digest), ':')) return NULL;
    return certificate->fingerprint;
}

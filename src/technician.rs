//! Passwordless access for a technician that the owner of this device authorized.
//!
//! The technician's secret key is generated on, and never leaves, the technician's computer.
//! Each device keeps only the public keys its owner accepted, so nothing in the program or on
//! a client's computer can be used to reach another client.

use hbb_common::{
    config::{Config, LocalConfig},
    get_time, log,
    password_security::{decrypt_str_or_original, encrypt_str_or_original},
    sodiumoxide::{
        base64,
        crypto::{hash::sha256, sign},
    },
    ResultType,
};
use serde_derive::{Deserialize, Serialize};
#[cfg(windows)]
use hbb_common::tokio;

const KEY_OPTION: &str = "technician-key";
const TRUSTED_OPTION: &str = "trusted-technicians";
const ENCRYPT_VERSION: &str = "00";
const MAX_LEN: usize = 1024;
const MAX_NAME_CHARS: usize = 64;
const MAX_TRUSTED: usize = 20;

#[derive(Clone, Debug, PartialEq, Serialize, Deserialize)]
struct Trusted {
    pk: String,
    name: String,
    fingerprint: String,
    added_at: i64,
}

fn encode(v: &[u8]) -> String {
    base64::encode(v, base64::Variant::Original)
}

// The target's ID stops a device the technician connects to from reusing the signature on another.
fn signed_data(target_id: &str, challenge: &str) -> Vec<u8> {
    format!("scantruck-technician-v1\n{target_id}\n{challenge}").into_bytes()
}

fn fingerprint_of(pk: &[u8]) -> String {
    sha256::hash(pk).0[..8]
        .chunks(2)
        .map(|c| format!("{:02X}{:02X}", c[0], c[1]))
        .collect::<Vec<_>>()
        .join("-")
}

fn load_key() -> Option<sign::SecretKey> {
    let stored = LocalConfig::get_option(KEY_OPTION);
    if stored.is_empty() {
        return None;
    }
    let (plain, decrypted, _) = decrypt_str_or_original(&stored, ENCRYPT_VERSION);
    if !decrypted {
        log::error!("The technician key can't be read on this computer");
        return None;
    }
    let sk = base64::decode(plain, base64::Variant::Original).ok()?;
    sign::SecretKey::from_slice(&sk)
}

/// Replaces the key of this computer. Every device that accepted the old one has to accept again.
pub fn generate_key() -> ResultType<()> {
    let (_, sk) = sign::gen_keypair();
    let plain = encode(&sk.0);
    let encrypted = encrypt_str_or_original(&plain, ENCRYPT_VERSION, MAX_LEN);
    if encrypted.is_empty() || encrypted == plain {
        hbb_common::bail!("Failed to encrypt the technician key");
    }
    LocalConfig::set_option(KEY_OPTION.to_owned(), encrypted);
    Ok(())
}

pub fn remove_key() {
    LocalConfig::set_option(KEY_OPTION.to_owned(), "".to_owned());
}

/// Empty when this computer has no technician key.
pub fn fingerprint() -> String {
    load_key()
        .map(|sk| fingerprint_of(&sk.public_key().0))
        .unwrap_or_default()
}

/// The public key and the signature to send when logging in to `target_id`.
pub fn sign_login(target_id: &str, challenge: &str) -> Option<(Vec<u8>, Vec<u8>)> {
    if challenge.is_empty() {
        return None;
    }
    let sk = load_key()?;
    let signature = sign::sign_detached(&signed_data(target_id, challenge), &sk);
    Some((sk.public_key().0.to_vec(), signature.to_bytes().to_vec()))
}

/// Whether the peer really holds the secret key of `pk`. It says nothing about trust.
pub fn verify_login(pk: &[u8], signature: &[u8], my_id: &str, challenge: &str) -> bool {
    if my_id.is_empty() || challenge.is_empty() {
        return false;
    }
    let (Some(pk), Ok(signature)) = (
        sign::PublicKey::from_slice(pk),
        sign::Signature::from_bytes(signature),
    ) else {
        return false;
    };
    sign::verify_detached(&signature, &signed_data(my_id, challenge), &pk)
}

fn load_trusted() -> Vec<Trusted> {
    serde_json::from_str(&Config::get_option(TRUSTED_OPTION)).unwrap_or_default()
}

pub fn is_trusted(pk: &[u8]) -> bool {
    let pk = encode(pk);
    load_trusted().iter().any(|t| t.pk == pk)
}

/// Only call this after the person at this device accepted.
pub fn trust(pk: &[u8], name: &str) -> ResultType<()> {
    let mut trusted = load_trusted();
    let encoded = encode(pk);
    if trusted.iter().any(|t| t.pk == encoded) {
        return Ok(());
    }
    if trusted.len() >= MAX_TRUSTED {
        hbb_common::bail!("Too many authorized technicians");
    }
    trusted.push(Trusted {
        pk: encoded,
        name: name.chars().take(MAX_NAME_CHARS).collect(),
        fingerprint: fingerprint_of(pk),
        added_at: get_time(),
    });
    Config::set_option(TRUSTED_OPTION.to_owned(), serde_json::to_string(&trusted)?);
    Ok(())
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn login_needs_the_key_the_target_and_the_challenge() {
        generate_key().unwrap();
        let (pk, sig) = sign_login("111", "abc").unwrap();
        assert!(verify_login(&pk, &sig, "111", "abc"));
        assert!(!verify_login(&pk, &sig, "222", "abc"));
        assert!(!verify_login(&pk, &sig, "111", "abd"));
        assert!(!verify_login(&pk, &[], "111", "abc"));
        assert!(!verify_login(&[], &sig, "111", "abc"));

        let other = sign::gen_keypair().0;
        assert!(!verify_login(&other.0, &sig, "111", "abc"));

        assert!(!is_trusted(&pk));
        trust(&pk, "Edilson").unwrap();
        assert!(is_trusted(&pk));
        assert!(!is_trusted(&other.0));

        Config::set_option(TRUSTED_OPTION.to_owned(), "".to_owned());
        assert!(!is_trusted(&pk));
        remove_key();
        assert!(sign_login("111", "abc").is_none());
    }
}

/// Remote sessions open on this device right now, or None when the service can't be asked.
#[cfg(windows)]
#[tokio::main(flavor = "current_thread")]
pub async fn controlled_session_count() -> Option<usize> {
    use crate::ipc::Data;
    let mut c = crate::ipc::connect(1000, "").await.ok()?;
    c.send(&Data::ControlledSessionCount(0)).await.ok()?;
    match c.next_timeout(1000).await {
        Ok(Some(Data::ControlledSessionCount(n))) => Some(n),
        _ => None,
    }
}

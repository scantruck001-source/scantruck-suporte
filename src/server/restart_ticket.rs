//! Lets the controller that asked for a restart log in again after the reboot, when the
//! one-time password it used has already been replaced.
//!
//! The ticket is bound to the controller's ID, needs the same password as before, and expires.

use hbb_common::{
    config::Config,
    get_time, log,
    password_security::{decrypt_str_or_original, encrypt_str_or_original},
    ResultType,
};
use serde_derive::{Deserialize, Serialize};
use std::path::PathBuf;

const LIFETIME_MS: i64 = 10 * 60 * 1000;
const ENCRYPT_VERSION: &str = "00";
const MAX_LEN: usize = 1024;

#[derive(Serialize, Deserialize)]
struct Ticket {
    peer_id: String,
    h1: Vec<u8>,
    created_at: i64,
}

impl Ticket {
    fn is_valid(&self, peer_id: &str, now: i64) -> bool {
        self.peer_id == peer_id
            && self.created_at <= now
            && now - self.created_at < LIFETIME_MS
    }
}

fn path() -> PathBuf {
    Config::path("restart_ticket")
}

pub fn save(peer_id: &str, h1: &[u8]) -> ResultType<()> {
    let ticket = serde_json::to_string(&Ticket {
        peer_id: peer_id.to_owned(),
        h1: h1.to_vec(),
        created_at: get_time(),
    })?;
    let encrypted = encrypt_str_or_original(&ticket, ENCRYPT_VERSION, MAX_LEN);
    if encrypted.is_empty() || encrypted == ticket {
        hbb_common::bail!("Failed to encrypt the restart ticket");
    }
    let path = path();
    if let Some(dir) = path.parent() {
        std::fs::create_dir_all(dir)?;
    }
    std::fs::write(path, encrypted)?;
    Ok(())
}

pub fn remove() {
    let path = path();
    if path.exists() {
        if let Err(e) = std::fs::remove_file(path) {
            log::error!("Failed to remove the restart ticket: {e}");
        }
    }
}

/// The password hash accepted from `peer_id`, if it restarted this device a short while ago.
pub fn load(peer_id: &str) -> Option<Vec<u8>> {
    let content = std::fs::read_to_string(path()).ok()?;
    let (ticket, decrypted, _) = decrypt_str_or_original(&content, ENCRYPT_VERSION);
    let ticket = if decrypted {
        serde_json::from_str::<Ticket>(&ticket).ok()
    } else {
        None
    };
    let now = get_time();
    match ticket {
        Some(t) if t.is_valid(peer_id, now) => Some(t.h1),
        Some(t) if t.is_valid(&t.peer_id, now) => None,
        _ => {
            remove();
            None
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn only_the_same_controller_within_the_lifetime_is_accepted() {
        save("123", b"hash").unwrap();
        assert_eq!(load("456"), None);
        assert_eq!(load("123"), Some(b"hash".to_vec()));
        remove();
        assert_eq!(load("123"), None);

        let t = Ticket {
            peer_id: "123".to_owned(),
            h1: vec![],
            created_at: 1_000,
        };
        assert!(t.is_valid("123", 1_000));
        assert!(!t.is_valid("123", 1_000 + LIFETIME_MS));
        assert!(!t.is_valid("123", 999));
    }
}

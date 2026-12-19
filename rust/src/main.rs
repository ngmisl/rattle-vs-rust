//! Counts the lines, words and bytes of its input, like `wc`.

use std::io::{self, Read, Write};
use std::process::ExitCode;

/// A space, or one of tab, line feed, vertical tab, form feed and carriage return.
fn is_space(byte: u8) -> bool {
    byte == 32 || (byte >= 9 && byte <= 13)
}

/// The lines and words that a chunk adds, and whether it ends inside a word.
fn scan(chunk: &[u8], in_word: bool) -> (usize, usize, bool) {
    let mut lines = 0;
    let mut words = 0;
    let mut inside = in_word;
    for &byte in chunk {
        if byte == 10 {
            lines += 1;
        }
        let space = is_space(byte);
        if !space && !inside {
            words += 1;
        }
        inside = !space;
    }
    (lines, words, inside)
}

/// Writes a number's digits at the end of the buffer, and returns where they start.
fn decimal(mut number: u64, digits: &mut [u8; 20]) -> usize {
    let mut start = 20;
    while start > 0 {
        start -= 1;
        digits[start] = 48 + (number % 10) as u8;
        number /= 10;
        if number == 0 {
            break;
        }
    }
    start
}

fn print(output: &mut impl Write, number: u64, end: &[u8]) -> io::Result<()> {
    let mut digits = [0; 20];
    let start = decimal(number, &mut digits);
    output.write_all(&digits[start..])?;
    output.write_all(end)
}

fn tally() -> io::Result<()> {
    let mut input = io::stdin().lock();
    let mut output = io::stdout().lock();
    let mut buffer = [0; 65536];
    let mut lines: u64 = 0;
    let mut words: u64 = 0;
    let mut bytes: u64 = 0;
    let mut in_word = false;
    loop {
        let count = input.read(&mut buffer)?;
        if count == 0 {
            break;
        }
        let seen = scan(&buffer[..count], in_word);
        lines = lines.saturating_add(seen.0 as u64);
        words = words.saturating_add(seen.1 as u64);
        bytes = bytes.saturating_add(count as u64);
        in_word = seen.2;
    }
    print(&mut output, lines, b" ")?;
    print(&mut output, words, b" ")?;
    print(&mut output, bytes, b"\n")
}

fn main() -> ExitCode {
    match tally() {
        Ok(()) => ExitCode::SUCCESS,
        Err(_) => ExitCode::FAILURE,
    }
}

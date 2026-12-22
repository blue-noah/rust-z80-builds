//! A function with loops, 32-bit arithmetic and a call to the runtime.
#![no_std]

#[panic_handler]
fn panic(_: &core::panic::PanicInfo) -> ! {
    loop {}
}

/// # Safety
/// `bytes` must have `length` bytes.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn checksum(bytes: *const u8, length: u16) -> u32 {
    let mut sum = 0x811c_9dc5_u32;
    for i in 0..usize::from(length) {
        // SAFETY: the caller's promise.
        sum = (sum ^ u32::from(unsafe { *bytes.add(i) })).wrapping_mul(0x0100_0193);
    }
    sum
}

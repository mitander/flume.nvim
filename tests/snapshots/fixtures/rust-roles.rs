struct Marker;
fn main() {
    let _marker = Marker;
    for value in [u32::MAX] {
        assert_eq!(Some(value), Some(u32::MAX));
    }
}

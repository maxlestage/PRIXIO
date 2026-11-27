//! The made-up figures of the demonstrations, shared by the server and the browser.
//! Everything is computed with integers (cents, tenths of a pixel), so both sides
//! write exactly the same text.

/// The offers of the hero and of the comparison: sellers A to E, in cents.
pub const OFFERS: [u32; 5] = [104_900, 108_900, 111_900, 119_900, 124_900];

/// A store of the "total price" example.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub struct Store {
    pub letter: char,
    pub product: u32,
    pub shipping: u32,
}

impl Store {
    pub fn total(&self) -> u32 {
        self.product + self.shipping
    }
}

pub const STORES: [Store; 3] = [
    Store {
        letter: 'A',
        product: 9_900,
        shipping: 900,
    },
    Store {
        letter: 'B',
        product: 10_400,
        shipping: 0,
    },
    Store {
        letter: 'C',
        product: 9_500,
        shipping: 1_500,
    },
];

/// The stores, cheapest first, by listed price or by total price.
pub fn sorted_stores(by_total: bool) -> Vec<Store> {
    let mut stores = STORES.to_vec();
    stores.sort_by_key(|s| if by_total { s.total() } else { s.product });
    stores
}

/// The basket example: the price of each product at sellers A and B, in cents.
pub const BASKET: [(u32, u32); 4] = [
    (10_000, 9_000),
    (5_000, 6_000),
    (3_000, 2_500),
    (20_000, 19_000),
];

/// Whether the product `row` is bought at seller A with strategy `mode` (0: all at A,
/// 1: all at B, 2: each product at its cheapest seller).
pub fn basket_at_a(mode: usize, row: usize) -> bool {
    match mode {
        0 => true,
        1 => false,
        _ => BASKET[row].0 <= BASKET[row].1,
    }
}

/// The total of the basket with strategy `mode`, in cents.
pub fn basket_total(mode: usize) -> u32 {
    (0..BASKET.len())
        .map(|row| {
            if basket_at_a(mode, row) {
                BASKET[row].0
            } else {
                BASKET[row].1
            }
        })
        .sum()
}

/// The number of orders of strategy `mode`.
pub fn basket_orders(mode: usize) -> usize {
    let at_a = (0..BASKET.len())
        .filter(|row| basket_at_a(mode, *row))
        .count();
    if at_a == 0 || at_a == BASKET.len() {
        1
    } else {
        2
    }
}

/// The cheaper alternatives to a €1,500 computer, in cents.
pub const ALTERNATIVES: [u32; 5] = [150_000, 125_000, 100_000, 85_000, 75_000];

/// The alert example: the price today, the price after the simulated drop and the
/// bounds of the target, in cents.
pub const ALERT_PRICE: u32 = 22_900;
pub const ALERT_DROP: u32 = 17_999;
pub const ALERT_MIN: u32 = 15_000;
pub const ALERT_MAX: u32 = 25_000;
pub const ALERT_TARGET: u32 = 18_000;

/// The periods of the price history, in days.
pub const PERIODS: [usize; 5] = [7, 30, 90, 180, 365];

const DAYS: usize = 365;

/// One year of made-up daily prices of the headphones, in cents, oldest first. The
/// last one is [`ALERT_PRICE`].
pub fn year() -> Vec<u32> {
    let mut seed: u32 = 0x5eed_1234;
    let mut prices = Vec::with_capacity(DAYS);
    for day in 0..DAYS as i32 {
        // A slow wave of ±15 €, over 120 days.
        let phase = day % 120;
        let wave = if phase < 60 { phase - 30 } else { 90 - phase } * 50;
        // A little noise of ±4 €.
        seed = seed.wrapping_mul(1_664_525).wrapping_add(1_013_904_223);
        let noise = ((seed >> 16) % 800) as i32 - 400;
        // Three real promotions, and a fake one: the price goes up before "dropping".
        let promo = match day {
            58..=66 => -3_000,
            196..=203 => -5_200,
            300..=309 => 2_600,
            310..=318 => -900,
            _ => 0,
        };
        let price = (23_300 + wave + noise + promo).max(17_999);
        // Shops like prices ending in 9.
        prices.push((price as u32 / 100) * 100 + 99);
    }
    prices[DAYS - 1] = ALERT_PRICE;
    prices
}

/// What the history shows for a period.
#[derive(Clone, Debug, PartialEq, Eq)]
pub struct History {
    pub current: u32,
    pub lowest: u32,
    pub highest: u32,
    pub average: u32,
    /// The line of the chart, in a 320 × 140 box.
    pub line: String,
    /// The same line, closed along the bottom of the box.
    pub area: String,
    /// Where the last point is, in thousandths of the height of the box.
    pub last_y: u32,
}

/// How good the current price is over the period.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Verdict {
    Good,
    Average,
    High,
}

impl History {
    /// The history of the last `PERIODS[period]` days.
    pub fn of(period: usize) -> History {
        let days = PERIODS[period.min(PERIODS.len() - 1)];
        let year = year();
        let slice = &year[DAYS - days..];
        let lowest = *slice.iter().min().unwrap_or(&0);
        let highest = *slice.iter().max().unwrap_or(&0);
        let average = slice.iter().sum::<u32>() / slice.len() as u32;
        let current = slice[slice.len() - 1];

        // At most 53 points: the last day is always one of them.
        let step = days.div_ceil(52);
        let mut points: Vec<u32> = slice.iter().rev().step_by(step).copied().collect();
        points.reverse();
        let span = (highest - lowest).max(1);
        // Tenths of a pixel: x over 320, y between 12 and 128.
        let x = |i: usize| (i * 3_200 / (points.len() - 1).max(1)) as u32;
        let y = |price: u32| 120 + (highest - price) * 1_160 / span;
        let tenth = |v: u32| format!("{}.{}", v / 10, v % 10);
        let mut line = String::new();
        for (i, price) in points.iter().enumerate() {
            line.push_str(if i == 0 { "M" } else { " L" });
            line.push_str(&format!("{} {}", tenth(x(i)), tenth(y(*price))));
        }
        let area = format!("{line} L320 140 L0 140 Z");
        History {
            current,
            lowest,
            highest,
            average,
            line,
            area,
            last_y: y(current) * 1_000 / 1_400,
        }
    }

    pub fn verdict(&self) -> Verdict {
        let span = (self.highest - self.lowest).max(1);
        let position = (self.current - self.lowest) * 100 / span;
        if position <= 30 {
            Verdict::Good
        } else if position >= 65 {
            Verdict::High
        } else {
            Verdict::Average
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn the_total_price_changes_the_winner() {
        assert_eq!(sorted_stores(false)[0].letter, 'C');
        assert_eq!(sorted_stores(true)[0].letter, 'B');
        assert_eq!(sorted_stores(true)[0].total(), 10_400);
    }

    #[test]
    fn the_split_basket_is_the_cheapest() {
        assert_eq!(basket_total(0), 38_000);
        assert_eq!(basket_total(1), 36_500);
        assert_eq!(basket_total(2), 35_500);
        assert_eq!(
            (basket_orders(0), basket_orders(1), basket_orders(2)),
            (1, 1, 2)
        );
    }

    #[test]
    fn the_history_is_stable_and_drawn_inside_its_box() {
        let year = year();
        assert_eq!(year.len(), 365);
        assert_eq!(year[364], ALERT_PRICE);
        assert_eq!(year, super::year(), "the same figures on both sides");
        for period in 0..PERIODS.len() {
            let h = History::of(period);
            assert!(h.lowest <= h.average && h.average <= h.highest);
            assert!(h.lowest <= h.current && h.current <= h.highest);
            assert!(h.line.starts_with("M0.0 "));
            assert!(h.area.ends_with(" Z"));
            assert!(h.last_y <= 1_000);
            assert!(h.line.matches('L').count() <= 53);
        }
        // The alert example drops to the lowest price of the year.
        assert!(History::of(4).lowest >= ALERT_DROP);
    }
}

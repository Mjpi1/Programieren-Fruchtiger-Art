-- seed.sql
-- Starting rows for the catalogue tables.
-- ALL NUMBERS ARE PLACEHOLDERS for testing, not balanced values.

INSERT INTO ruleset (id, name, starting_cash, emission_per_tick, co2_limit,
                     tax_interval_ticks, payment_deadline_ticks,
                     years_per_tick, plot_price)
VALUES (1, 'standard', 100, 1.0, 1000.0, 20, 5, 0.25, 200);

INSERT INTO tax_bracket (ruleset_id, tax_type, threshold, rate) VALUES
    (1, 'income',          0, 0.10),
    (1, 'income',        500, 0.20),
    (1, 'income',       2000, 0.30),
    (1, 'inheritance',     0, 0.10),
    (1, 'inheritance',  1000, 0.30),
    (1, 'inheritance',  5000, 0.50);

INSERT INTO tree_species (id, name, planting_cost, growth_speed,
                          wood_value_per_size, co2_per_size, unlock_cost)
VALUES
    (1, 'fir',   10, 1.0, 10.0, 1.0,   0),
    (2, 'oak',   30, 0.5, 40.0, 2.0, 300),
    (3, 'apple', 50, 0.7, 20.0, 1.5, 800);

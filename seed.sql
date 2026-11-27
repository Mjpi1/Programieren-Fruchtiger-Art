-- seed.sql
-- Starting rows for the catalogue tables.
-- Testing values to start the simulation. They are not final balancing and
-- can be changed at any time with an UPDATE or by editing this file.

INSERT INTO ruleset (id, name, starting_cash, emission_per_tick, co2_limit,
                     tax_interval_ticks, payment_deadline_ticks,
                     seconds_per_tick, years_per_tick, plot_price,
                     starting_co2, death_chance_at_20, death_chance_per_year)
VALUES (1, 'standard', 1000, 1.0, 1000.0, 120, 60, 1.0, 0.25, 2000,
        400.0, 0.001, 0.001);

-- Flat 50% for now (one bracket per tax, starting at 0).
-- Progression can be added later by adding more rows.
INSERT INTO tax_bracket (ruleset_id, tax_type, threshold, rate) VALUES
    (1, 'income',      0, 0.50),
    (1, 'inheritance', 0, 0.50);

-- co2_per_size: ppm of CO2 a tree takes from the air per growth unit.
-- Chosen so that one full plot of fir trees (9 x 0.1 = 0.9 ppm per tick)
-- roughly matches the emissions of 1.0 ppm per tick, so the test game is
-- not trivially won or lost.
INSERT INTO tree_species (id, name, planting_cost, growth_speed,
                          wood_value_per_size, co2_per_size, unlock_cost)
VALUES
    (1, 'fir',   10, 1.0, 10.0, 0.10,   0),
    (2, 'oak',   30, 0.5, 40.0, 0.20, 300),
    (3, 'apple', 50, 0.7, 20.0, 0.15, 800);

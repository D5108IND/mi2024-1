BEGIN;

DO $$
DECLARE
    v_unit_id BIGINT;
    v_result TEXT;
BEGIN
    SELECT unit_id INTO v_unit_id
    FROM oiaz.unit WHERE unit_code = 'MIC-01';

    IF v_unit_id IS NULL THEN
        RAISE EXCEPTION 'Тестові дані відсутні: спочатку виконайте db/01_init_mic_data.sql';
    END IF;

    CALL oiaz.sp_submit_mic_assessment(
        v_unit_id, 'Тестовий напрямок', CURRENT_DATE,
        'Позитивний тест процедури',
        'Перевірка автоматичного встановлення критичного рівня.',
        '[{"weapon_type":"Тестовий тип X","category":"production","quantity":150},
          {"weapon_type":"Тестовий тип Y","category":"usage","quantity":10}]'::jsonb,
        100
    );

    IF NOT EXISTS (
        SELECT 1 FROM oiaz.report
        WHERE title = 'Позитивний тест процедури' AND severity = 3
    ) THEN
        RAISE EXCEPTION 'ПОМИЛКА: severity не встановлено на рівні 3';
    END IF;
    RAISE NOTICE 'PASS: позитивний тест процедури та severity=3';

    BEGIN
        CALL oiaz.sp_submit_mic_assessment(
            -999999, 'Тест', CURRENT_DATE, 'Невірний unit_id', NULL,
            '[{"weapon_type":"Тест","category":"production","quantity":1}]'::jsonb, 100
        );
        RAISE EXCEPTION 'ПОМИЛКА ТЕСТУ: очікувалося відхилення невідомого unit_id';
    EXCEPTION WHEN foreign_key_violation THEN
        RAISE NOTICE 'PASS: невідомий unit_id відхилено';
    END;

    BEGIN
        CALL oiaz.sp_submit_mic_assessment(
            v_unit_id, 'Тест', CURRENT_DATE, 'Негативна кількість', NULL,
            '[{"weapon_type":"Тест","category":"production","quantity":-1}]'::jsonb, 100
        );
        RAISE EXCEPTION 'ПОМИЛКА ТЕСТУ: очікувалося відхилення від’ємної кількості';
    EXCEPTION WHEN invalid_parameter_value THEN
        RAISE NOTICE 'PASS: від’ємну кількість відхилено';
    END;

    BEGIN
        CALL oiaz.sp_submit_mic_assessment(
            v_unit_id, 'Тест', CURRENT_DATE, 'Дублікати', NULL,
            '[{"weapon_type":"Однаковий тип","category":"production","quantity":1},
              {"weapon_type":"Однаковий тип","category":"usage","quantity":1}]'::jsonb, 100
        );
        RAISE EXCEPTION 'ПОМИЛКА ТЕСТУ: очікувалося відхилення дубліката';
    EXCEPTION WHEN unique_violation THEN
        RAISE NOTICE 'PASS: дубль weapon_type відхилено';
    END;

    v_result := oiaz.fn_missile_stockpile_balance('Східний', 14);
    IF v_result NOT IN (
        'Виснаження стратегічного запасу',
        'Паритет виробництва та витрат',
        'Накопичення потенціалу для масованого удару'
    ) THEN
        RAISE EXCEPTION 'Функція повернула неочікуваний результат: %', v_result;
    END IF;
    RAISE NOTICE 'PASS: аналітична функція повернула допустимий висновок: %', v_result;

    BEGIN
        PERFORM oiaz.fn_missile_stockpile_balance('Східний', 0);
        RAISE EXCEPTION 'ПОМИЛКА ТЕСТУ: очікувалося відхилення p_days=0';
    EXCEPTION WHEN invalid_parameter_value THEN
        RAISE NOTICE 'PASS: нульовий період відхилено';
    END;
END;
$$;

ROLLBACK;

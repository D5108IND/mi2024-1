-- Функція аналітичного оцінювання балансу за напрямком і періодом.
CREATE OR REPLACE FUNCTION oiaz.fn_missile_stockpile_balance(
    p_direction TEXT,
    p_days      INT
)
RETURNS TEXT
LANGUAGE plpgsql
STABLE
AS $$
DECLARE
    v_balance BIGINT;
BEGIN
    IF p_direction IS NULL OR length(trim(p_direction)) = 0 THEN
        RAISE EXCEPTION 'Напрямок не може бути порожнім'
            USING ERRCODE = '22023';
    END IF;

    IF p_days IS NULL OR p_days <= 0 OR p_days > 3650 THEN
        RAISE EXCEPTION 'Період p_days має бути в межах від 1 до 3650 днів'
            USING ERRCODE = '22023';
    END IF;

    SELECT COALESCE(SUM(
        CASE
            WHEN ri.item_category IN ('production', 'receipt') THEN ri.quantity
            WHEN ri.item_category = 'usage' THEN -ri.quantity
            ELSE 0
        END
    ), 0)
    INTO v_balance
    FROM oiaz.report r
    JOIN oiaz.report_item ri ON ri.report_id = r.report_id
    WHERE r.direction = trim(p_direction)
      AND r.report_date >= CURRENT_DATE - (p_days - 1)
      AND r.report_date <= CURRENT_DATE;

    IF v_balance < 0 THEN
        RETURN 'Виснаження стратегічного запасу';
    ELSIF v_balance = 0 THEN
        RETURN 'Паритет виробництва та витрат';
    ELSE
        RETURN 'Накопичення потенціалу для масованого удару';
    END IF;
END;
$$;

CREATE OR REPLACE PROCEDURE oiaz.sp_submit_mic_assessment(
    IN p_unit_id             BIGINT,
    IN p_direction           TEXT,
    IN p_report_date         DATE,
    IN p_title               TEXT,
    IN p_summary             TEXT,
    IN p_items               JSONB,
    IN p_critical_threshold  INT DEFAULT 100
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_report_id       BIGINT;
    v_item            JSONB;
    v_weapon_type     TEXT;
    v_category        TEXT;
    v_quantity        INT;
    v_total_produced  BIGINT := 0;
    v_report_code     TEXT;
BEGIN
    IF p_unit_id IS NULL OR NOT EXISTS (
        SELECT 1 FROM oiaz.unit WHERE unit_id = p_unit_id
    ) THEN
        RAISE EXCEPTION 'Підрозділ із unit_id=% не існує', p_unit_id
            USING ERRCODE = '23503';
    END IF;

    IF p_direction IS NULL OR length(trim(p_direction)) = 0 THEN
        RAISE EXCEPTION 'Стратегічний напрямок не може бути порожнім'
            USING ERRCODE = '22023';
    END IF;

    IF p_report_date IS NULL OR p_report_date > CURRENT_DATE THEN
        RAISE EXCEPTION 'Дата звіту не може бути порожньою або майбутньою'
            USING ERRCODE = '22023';
    END IF;

    IF p_title IS NULL OR length(trim(p_title)) = 0 THEN
        RAISE EXCEPTION 'Назва звіту не може бути порожньою'
            USING ERRCODE = '22023';
    END IF;

    IF p_items IS NULL OR jsonb_typeof(p_items) <> 'array'
       OR jsonb_array_length(p_items) = 0 THEN
        RAISE EXCEPTION 'p_items має бути непорожнім JSON-масивом'
            USING ERRCODE = '22023';
    END IF;

    IF p_critical_threshold IS NULL OR p_critical_threshold <= 0 THEN
        RAISE EXCEPTION 'Критичний поріг має бути додатним числом'
            USING ERRCODE = '22023';
    END IF;

    FOR v_item IN SELECT value FROM jsonb_array_elements(p_items)
    LOOP
        IF jsonb_typeof(v_item) <> 'object'
           OR NOT (v_item ? 'weapon_type')
           OR NOT (v_item ? 'category')
           OR NOT (v_item ? 'quantity') THEN
            RAISE EXCEPTION 'Кожен елемент має містити weapon_type, category, quantity'
                USING ERRCODE = '22023';
        END IF;

        v_weapon_type := trim(v_item->>'weapon_type');
        v_category := v_item->>'category';

        IF v_weapon_type IS NULL OR v_weapon_type = '' THEN
            RAISE EXCEPTION 'weapon_type не може бути порожнім'
                USING ERRCODE = '22023';
        END IF;

        IF v_category IS NULL OR v_category NOT IN ('production', 'receipt', 'usage') THEN
            RAISE EXCEPTION 'Недопустима категорія показника: %', v_category
                USING ERRCODE = '22023';
        END IF;

        IF (v_item->>'quantity') !~ '^[0-9]+$' THEN
            RAISE EXCEPTION 'quantity має бути цілим невід’ємним числом для типу %',
                v_weapon_type USING ERRCODE = '22023';
        END IF;

        v_quantity := (v_item->>'quantity')::INT;
        IF v_quantity < 0 THEN
            RAISE EXCEPTION 'Від’ємні значення quantity заборонені'
                USING ERRCODE = '22023';
        END IF;
    END LOOP;

    IF EXISTS (
        SELECT 1
        FROM jsonb_array_elements(p_items) AS x(value)
        GROUP BY lower(trim(value->>'weapon_type'))
        HAVING count(*) > 1
    ) THEN
        RAISE EXCEPTION 'Пакет містить дублікати weapon_type'
            USING ERRCODE = '23505';
    END IF;

    SELECT COALESCE(SUM((value->>'quantity')::BIGINT), 0)
    INTO v_total_produced
    FROM jsonb_array_elements(p_items) AS x(value)
    WHERE value->>'category' = 'production';

    v_report_code := 'MIC-' || to_char(clock_timestamp(), 'YYYYMMDDHH24MISSMS')
                     || '-' || pg_backend_pid();

    INSERT INTO oiaz.report
        (report_code, unit_id, report_date, direction, title, summary, severity)
    VALUES
        (v_report_code, p_unit_id, p_report_date, trim(p_direction),
         trim(p_title), p_summary,
         CASE WHEN v_total_produced > p_critical_threshold THEN 3 ELSE 2 END)
    RETURNING report_id INTO v_report_id;

    FOR v_item IN SELECT value FROM jsonb_array_elements(p_items)
    LOOP
        INSERT INTO oiaz.report_item
            (report_id, weapon_type, item_category, quantity)
        VALUES
            (v_report_id,
             trim(v_item->>'weapon_type'),
             v_item->>'category',
             (v_item->>'quantity')::INT);
    END LOOP;

    RAISE NOTICE 'Звіт % успішно зареєстровано. report_id=%, severity=%',
        v_report_code, v_report_id,
        CASE WHEN v_total_produced > p_critical_threshold THEN 3 ELSE 2 END;
END;
$$;

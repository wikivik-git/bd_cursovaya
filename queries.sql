SET client_min_messages = warning;
\set QUIET on
\encoding UTF8
\pset null '-'
\pset border 2

\set course_expr '(EXTRACT(YEAR FROM CURRENT_DATE)::int - c.admission_year + CASE WHEN EXTRACT(MONTH FROM CURRENT_DATE) >= 9 THEN 1 ELSE 0 END)'

\echo
\echo '  0   - справочники (факультеты, кафедры, группы, дисциплины, преподаватели)'
\echo '  1   - студенты: по группам / курсам / возрасту / детям / стипендии'
\echo '  2   - преподаватели: по кафедрам / факультету / категориям / полу / возрасту / детям / зарплате / степеням'
\echo '  3   - преподаватели, проводившие занятия по дисциплине в группе / на курсе'
\echo '  4   - преподаватели, проводившие занятия заданных видов в группе / на курсе в семестре'
\echo '  5   - студенты групп, сдавшие зачёт / экзамен по дисциплине с оценкой'
\echo '  6   - преподаватели, принимавшие экзамены в группах по дисциплинам в семестре'
\echo '  7   - студенты, получившие оценку у заданного преподавателя'
\echo '  8   - студенты и темы дипломных работ по кафедре / руководителю'
\echo '  9   - руководители дипломных работ по кафедре / факультету и категориям'
\echo '  10  - нагрузка преподавателей'
-- Запросы для защиты
\echo '  11  - статистика по студентам: пол, средний возраст, % со стипендией'
\echo '  12  - преподаватели кафедры / факультета по должностям, средняя зарплата'
\echo '  13  - студенты и руководители их дипломных работ по кафедре / факультету'
\echo '  all - выполнить подряд запросы 1-13'
\prompt 'Какой запрос выполнить? ' q_no

SELECT (:'q_no' = '0')              AS r0,  (:'q_no' IN ('1',  'all')) AS r1,
       (:'q_no' IN ('2',  'all'))   AS r2,  (:'q_no' IN ('3',  'all')) AS r3,
       (:'q_no' IN ('4',  'all'))   AS r4,  (:'q_no' IN ('5',  'all')) AS r5,
       (:'q_no' IN ('6',  'all'))   AS r6,  (:'q_no' IN ('7',  'all')) AS r7,
       (:'q_no' IN ('8',  'all'))   AS r8,  (:'q_no' IN ('9',  'all')) AS r9,
       (:'q_no' IN ('10', 'all'))   AS r10, (:'q_no' IN ('11', 'all')) AS r11,
       (:'q_no' IN ('12', 'all'))   AS r12, (:'q_no' IN ('13', 'all')) AS r13
\gset

-- =====================================================================
-- 0. Справочники (подсказки для ввода)
-- =====================================================================
\if :r0
\echo
\echo '=== Факультеты и кафедры ==='
SELECT f.title AS "Факультет", d.title AS "Кафедра"
FROM faculty f LEFT JOIN department d ON d.faculty_id = f.id
ORDER BY f.title, d.title;

\echo '=== Группы ==='
SELECT g.title AS "Группа", f.title AS "Факультет", c.title AS "Учебный план",
       :course_expr AS "Курс сейчас"
FROM study_group g
JOIN faculty f    ON f.id = g.faculty_id
JOIN curriculum c ON c.id = g.curriculum_id
ORDER BY g.title;

\echo '=== Дисциплины и виды занятий ==='
SELECT title AS "Дисциплина" FROM discipline ORDER BY title;
SELECT title AS "Вид занятий" FROM lesson_type ORDER BY title;

\echo '=== Преподаватели ==='
SELECT t.last_name AS "Фамилия", t.first_name AS "Имя", d.title AS "Кафедра",
       tp.category AS "Категория"
FROM teacher t
JOIN teacher_position tp ON tp.teacher_id = t.id
JOIN department d        ON d.id = tp.department_id
ORDER BY t.last_name, d.title;
\endif

-- =====================================================================
-- Запрос 1. Список и число студентов указанных групп либо указанного
-- курса (курсов) факультета, либо факультета полностью - с отбором
-- по возрасту, наличию детей, получению и размеру стипендии.
-- =====================================================================
\if :r1
\echo
\echo '=== Запрос 1. Студенты ==='
\prompt 'Группы через запятую (напр. ПИ-231,ПИ-232; пусто - не задано): ' p_groups
\prompt 'Факультет (полное название; пусто - любой): ' p_faculty
\prompt 'Курсы через запятую (напр. 2,3; пусто - любой): ' p_courses
\prompt 'Статус (учится / академический отпуск / отчислен / выпускник; пусто - учатся и в академе): ' p_status
\prompt 'Возраст от (пусто - не задано): ' p_age_from
\prompt 'Возраст до (пусто - не задано): ' p_age_to
\prompt 'Есть дети (да / нет; пусто - не важно): ' p_children
\prompt 'Получает стипендию (да / нет; пусто - не важно): ' p_stip
\prompt 'Размер стипендии от (пусто - не задано): ' p_stip_min
\prompt 'Размер стипендии до (пусто - не задано): ' p_stip_max

DROP TABLE IF EXISTS tmp_q2;
CREATE TEMP TABLE tmp_q2 AS
SELECT * FROM (
    SELECT s.id,
           s.last_name || ' ' || s.first_name || COALESCE(' ' || s.middle_name, '') AS fio,
           g.title AS grp,
           f.title AS faculty,
           :course_expr AS course,
           EXTRACT(YEAR FROM age(CURRENT_DATE, s.birth_date))::int AS age,
           s.children_count,
           s.scholarship,
           s.status
    FROM student s
    JOIN study_group g ON g.id = s.group_id
    JOIN faculty f     ON f.id = g.faculty_id
    JOIN curriculum c  ON c.id = g.curriculum_id
) q
WHERE COALESCE(lower(q.grp) = ANY (regexp_split_to_array(lower(NULLIF(btrim(:'p_groups'), '')), '\s*,\s*')), TRUE)
  AND COALESCE(lower(q.faculty) = lower(NULLIF(btrim(:'p_faculty'), '')), TRUE)
  AND COALESCE(q.course = ANY (regexp_split_to_array(NULLIF(btrim(:'p_courses'), ''), '\s*,\s*')::int[]), TRUE)
  AND COALESCE(q.status = NULLIF(btrim(:'p_status'), ''),
               q.status IN ('учится', 'академический отпуск'))
  AND COALESCE(q.age >= NULLIF(:'p_age_from', '')::int, TRUE)
  AND COALESCE(q.age <= NULLIF(:'p_age_to', '')::int, TRUE)
  AND CASE lower(btrim(:'p_children')) WHEN 'да'  THEN q.children_count > 0
                                       WHEN 'нет' THEN q.children_count = 0
                                       ELSE TRUE END
  AND CASE lower(btrim(:'p_stip'))     WHEN 'да'  THEN q.scholarship > 0
                                       WHEN 'нет' THEN q.scholarship = 0
                                       ELSE TRUE END
  AND COALESCE(q.scholarship >= NULLIF(:'p_stip_min', '')::numeric, TRUE)
  AND COALESCE(q.scholarship <= NULLIF(:'p_stip_max', '')::numeric, TRUE);

SELECT fio AS "ФИО", grp AS "Группа", course AS "Курс", age AS "Возраст",
       children_count AS "Детей", scholarship AS "Стипендия", status AS "Статус"
FROM tmp_q2
ORDER BY grp, fio;

SELECT count(*) AS "Всего студентов" FROM tmp_q2;
\endif

-- =====================================================================
-- Запрос 2. Список и число преподавателей указанных кафедр либо
-- факультета полностью либо указанных категорий - по полу, году рождения,
-- возрасту, наличию и количеству детей, зарплате, аспирантуре,
-- защите кандидатской / докторской в указанный период.
-- Преподаватель с двумя должностями выводится по строке на должность.
-- =====================================================================
\if :r2
\echo
\echo '=== Запрос 2. Преподаватели ==='
\prompt 'Кафедры через запятую (полные названия; пусто - не задано): ' p_departments
\prompt 'Факультет (полное название; пусто - любой): ' p_faculty
\prompt 'Категории через запятую (ассистент, старший преподаватель, доцент, профессор; пусто - любые): ' p_categories
\prompt 'Пол (М / Ж; пусто - любой): ' p_gender
\prompt 'Год рождения от: ' p_year_from
\prompt 'Год рождения до: ' p_year_to
\prompt 'Возраст от: ' p_age_from
\prompt 'Возраст до: ' p_age_to
\prompt 'Есть дети (да / нет; пусто - не важно): ' p_children
\prompt 'Количество детей от: ' p_kids_min
\prompt 'Количество детей до: ' p_kids_max
\prompt 'Зарплата от: ' p_salary_min
\prompt 'Зарплата до: ' p_salary_max
\prompt 'Является аспирантом (да / нет; пусто - не важно): ' p_postgraduate
\prompt 'Защитил кандидатскую с даты (ГГГГ-ММ-ДД): ' p_cand_from
\prompt 'Защитил кандидатскую по дату (ГГГГ-ММ-ДД): ' p_cand_to
\prompt 'Защитил докторскую с даты (ГГГГ-ММ-ДД): ' p_doc_from
\prompt 'Защитил докторскую по дату (ГГГГ-ММ-ДД): ' p_doc_to

DROP TABLE IF EXISTS tmp_q3;
CREATE TEMP TABLE tmp_q3 AS
SELECT * FROM (
    SELECT t.id,
           t.last_name || ' ' || t.first_name || COALESCE(' ' || t.middle_name, '') AS fio,
           t.gender, t.birth_date,
           EXTRACT(YEAR FROM t.birth_date)::int                    AS birth_year,
           EXTRACT(YEAR FROM age(CURRENT_DATE, t.birth_date))::int AS age,
           t.children_count, t.is_postgraduate, t.academic_title,
           t.candidate_defense_date, t.doctor_defense_date,
           d.title AS department, f.title AS faculty,
           tp.category, tp.salary
    FROM teacher t
    JOIN teacher_position tp ON tp.teacher_id = t.id
    JOIN department d        ON d.id = tp.department_id
    JOIN faculty f           ON f.id = d.faculty_id
) q
WHERE COALESCE(lower(q.department) = ANY (regexp_split_to_array(lower(NULLIF(btrim(:'p_departments'), '')), '\s*,\s*')), TRUE)
  AND COALESCE(lower(q.faculty) = lower(NULLIF(btrim(:'p_faculty'), '')), TRUE)
  AND COALESCE(lower(q.category) = ANY (regexp_split_to_array(lower(NULLIF(btrim(:'p_categories'), '')), '\s*,\s*')), TRUE)
  AND COALESCE(q.gender = upper(NULLIF(btrim(:'p_gender'), '')), TRUE)
  AND COALESCE(q.birth_year >= NULLIF(:'p_year_from', '')::int, TRUE)
  AND COALESCE(q.birth_year <= NULLIF(:'p_year_to', '')::int, TRUE)
  AND COALESCE(q.age >= NULLIF(:'p_age_from', '')::int, TRUE)
  AND COALESCE(q.age <= NULLIF(:'p_age_to', '')::int, TRUE)
  AND CASE lower(btrim(:'p_children')) WHEN 'да'  THEN q.children_count > 0
                                       WHEN 'нет' THEN q.children_count = 0
                                       ELSE TRUE END
  AND COALESCE(q.children_count >= NULLIF(:'p_kids_min', '')::int, TRUE)
  AND COALESCE(q.children_count <= NULLIF(:'p_kids_max', '')::int, TRUE)
  AND COALESCE(q.salary >= NULLIF(:'p_salary_min', '')::numeric, TRUE)
  AND COALESCE(q.salary <= NULLIF(:'p_salary_max', '')::numeric, TRUE)
  AND CASE lower(btrim(:'p_postgraduate')) WHEN 'да'  THEN q.is_postgraduate = 1
                                           WHEN 'нет' THEN q.is_postgraduate = 0
                                           ELSE TRUE END
  AND (NULLIF(:'p_cand_from', '')::date IS NULL OR q.candidate_defense_date >= NULLIF(:'p_cand_from', '')::date)
  AND (NULLIF(:'p_cand_to',   '')::date IS NULL OR q.candidate_defense_date <= NULLIF(:'p_cand_to',   '')::date)
  AND (NULLIF(:'p_doc_from',  '')::date IS NULL OR q.doctor_defense_date    >= NULLIF(:'p_doc_from',  '')::date)
  AND (NULLIF(:'p_doc_to',    '')::date IS NULL OR q.doctor_defense_date    <= NULLIF(:'p_doc_to',    '')::date);

SELECT fio AS "ФИО", gender AS "Пол", birth_date AS "Дата рождения", age AS "Возраст",
       children_count AS "Детей",
       CASE is_postgraduate WHEN 1 THEN 'да' ELSE 'нет' END AS "Аспирант",
       academic_title AS "Звание",
       candidate_defense_date AS "Канд. защита", doctor_defense_date AS "Докт. защита",
       department AS "Кафедра", category AS "Категория", salary AS "Зарплата"
FROM tmp_q3
ORDER BY department, category, fio;

SELECT count(DISTINCT id) AS "Всего преподавателей" FROM tmp_q3;
\endif

-- =====================================================================
-- Запрос 3. Список и число преподавателей, проводивших (проводящих)
-- занятия по указанной дисциплине в указанной группе либо на указанном
-- курсе указанного факультета.
-- =====================================================================
\if :r3
\echo
\echo '=== Запрос 3. Преподаватели по дисциплине ==='
\prompt 'Дисциплина (полное название, напр. Базы данных): ' p_discipline
\prompt 'Группы через запятую (пусто - не задано): ' p_groups
\prompt 'Факультет (полное название; пусто - любой): ' p_faculty
\prompt 'Курсы через запятую (пусто - любой): ' p_courses

DROP TABLE IF EXISTS tmp_q4;
CREATE TEMP TABLE tmp_q4 AS
SELECT * FROM (
    SELECT t.id AS teacher_id,
           t.last_name || ' ' || t.first_name || COALESCE(' ' || t.middle_name, '') AS fio,
           d.title  AS department,
           ds.title AS discipline,
           g.title  AS grp,
           f.title  AS faculty,
           :course_expr AS course
    FROM teaching_load tl
    JOIN teaching_assignment ta ON ta.id = tl.assignment_id
    JOIN teacher t              ON t.id  = tl.teacher_id
    JOIN department d           ON d.id  = ta.department_id
    JOIN study_group g          ON g.id  = ta.group_id
    JOIN faculty f              ON f.id  = g.faculty_id
    JOIN curriculum c           ON c.id  = g.curriculum_id
    JOIN curriculum_item ci     ON ci.id = ta.curriculum_item_id
    JOIN discipline ds          ON ds.id = ci.discipline_id
) q
WHERE COALESCE(lower(q.discipline) = lower(NULLIF(btrim(:'p_discipline'), '')), TRUE)
  AND COALESCE(lower(q.grp) = ANY (regexp_split_to_array(lower(NULLIF(btrim(:'p_groups'), '')), '\s*,\s*')), TRUE)
  AND COALESCE(lower(q.faculty) = lower(NULLIF(btrim(:'p_faculty'), '')), TRUE)
  AND COALESCE(q.course = ANY (regexp_split_to_array(NULLIF(btrim(:'p_courses'), ''), '\s*,\s*')::int[]), TRUE);

SELECT fio AS "ФИО", department AS "Кафедра", discipline AS "Дисциплина",
       string_agg(DISTINCT grp, ', ' ORDER BY grp) AS "Группы"
FROM tmp_q4
GROUP BY teacher_id, fio, department, discipline
ORDER BY fio, discipline;

SELECT count(DISTINCT teacher_id) AS "Всего преподавателей" FROM tmp_q4;
\endif

-- =====================================================================
-- Запрос 4. Перечень и число преподавателей, проводивших (проводящих)
-- лекционные, семинарские и другие виды занятий в указанной группе либо
-- на указанном курсе факультета в указанном семестре либо за период.
-- Семестр - номер семестра по учебному плану; период задаётся
-- диапазоном номеров семестров (для одного семестра: от = до).
-- =====================================================================
\if :r4
\echo
\echo '=== Запрос 4. Преподаватели по видам занятий ==='
\prompt 'Виды занятий через запятую (Лекции, Семинары, Лабораторные работы, Консультации, Курсовые работы; пусто - любые): ' p_lesson_types
\prompt 'Группы через запятую (пусто - не задано): ' p_groups
\prompt 'Факультет (полное название; пусто - любой): ' p_faculty
\prompt 'Курсы через запятую (пусто - любой): ' p_courses
\prompt 'Семестр / начало периода (номер семестра, 1-8): ' p_sem_from
\prompt 'Конец периода (номер семестра; пусто - равен началу): ' p_sem_to

DROP TABLE IF EXISTS tmp_q5;
CREATE TEMP TABLE tmp_q5 AS
SELECT * FROM (
    SELECT t.id AS teacher_id,
           t.last_name || ' ' || t.first_name || COALESCE(' ' || t.middle_name, '') AS fio,
           d.title  AS department,
           lt.title AS lesson_type,
           ds.title AS discipline,
           g.title  AS grp,
           f.title  AS faculty,
           ci.semester_no,
           :course_expr AS course
    FROM teaching_load tl
    JOIN teaching_assignment ta ON ta.id = tl.assignment_id
    JOIN teacher t              ON t.id  = tl.teacher_id
    JOIN lesson_type lt         ON lt.id = tl.lesson_type_id
    JOIN department d           ON d.id  = ta.department_id
    JOIN study_group g          ON g.id  = ta.group_id
    JOIN faculty f              ON f.id  = g.faculty_id
    JOIN curriculum c           ON c.id  = g.curriculum_id
    JOIN curriculum_item ci     ON ci.id = ta.curriculum_item_id
    JOIN discipline ds          ON ds.id = ci.discipline_id
) q
WHERE COALESCE(lower(q.lesson_type) = ANY (regexp_split_to_array(lower(NULLIF(btrim(:'p_lesson_types'), '')), '\s*,\s*')), TRUE)
  AND COALESCE(lower(q.grp) = ANY (regexp_split_to_array(lower(NULLIF(btrim(:'p_groups'), '')), '\s*,\s*')), TRUE)
  AND COALESCE(lower(q.faculty) = lower(NULLIF(btrim(:'p_faculty'), '')), TRUE)
  AND COALESCE(q.course = ANY (regexp_split_to_array(NULLIF(btrim(:'p_courses'), ''), '\s*,\s*')::int[]), TRUE)
  AND COALESCE(q.semester_no >= NULLIF(:'p_sem_from', '')::int, TRUE)
  AND COALESCE(q.semester_no <= COALESCE(NULLIF(:'p_sem_to', '')::int, NULLIF(:'p_sem_from', '')::int), TRUE);

SELECT fio AS "ФИО", department AS "Кафедра", lesson_type AS "Вид занятий",
       string_agg(DISTINCT discipline, ', ' ORDER BY discipline) AS "Дисциплины",
       string_agg(DISTINCT grp, ', ' ORDER BY grp)               AS "Группы",
       string_agg(DISTINCT semester_no::text, ', ' ORDER BY semester_no::text) AS "Семестры"
FROM tmp_q5
GROUP BY teacher_id, fio, department, lesson_type
ORDER BY lesson_type, fio;

SELECT lesson_type AS "Вид занятий", count(DISTINCT teacher_id) AS "Преподавателей"
FROM tmp_q5 GROUP BY lesson_type ORDER BY lesson_type;

SELECT count(DISTINCT teacher_id) AS "Всего преподавателей" FROM tmp_q5;
\endif

-- =====================================================================
-- Запрос 5. Список и число студентов указанных групп, сдавших зачёт
-- либо экзамен по указанной дисциплине с указанной оценкой.
-- Учитывается итоговый результат (последняя попытка).
-- Для зачёта: 5 = «зачтено», 2 = «не зачтено».
-- =====================================================================
\if :r5
\echo
\echo '=== Запрос 5. Студенты, сдавшие зачёт / экзамен ==='
\prompt 'Группы через запятую (напр. ПИ-231,ПИ-232; пусто - все): ' p_groups
\prompt 'Дисциплина (полное название): ' p_discipline
\prompt 'Форма контроля (зачёт / экзамен; пусто - любая): ' p_control
\prompt 'Оценки через запятую (напр. 4,5; для зачёта 5 = зачтено; пусто - любая): ' p_grades

DROP TABLE IF EXISTS tmp_q6;
CREATE TEMP TABLE tmp_q6 AS
WITH last_attempt AS (
    SELECT DISTINCT ON (er.student_id, er.curriculum_item_id) er.*
    FROM exam_result er
    ORDER BY er.student_id, er.curriculum_item_id, er.attempt_no DESC
)
SELECT * FROM (
    SELECT s.id AS student_id,
           s.last_name || ' ' || s.first_name || COALESCE(' ' || s.middle_name, '') AS fio,
           g.title  AS grp,
           ds.title AS discipline,
           ci.control_form,
           ci.semester_no,
           la.grade,
           la.attempt_no,
           la.exam_date
    FROM last_attempt la
    JOIN student s          ON s.id  = la.student_id
    JOIN study_group g      ON g.id  = s.group_id
    JOIN curriculum_item ci ON ci.id = la.curriculum_item_id
    JOIN discipline ds      ON ds.id = ci.discipline_id
) q
WHERE COALESCE(lower(q.grp) = ANY (regexp_split_to_array(lower(NULLIF(btrim(:'p_groups'), '')), '\s*,\s*')), TRUE)
  AND COALESCE(lower(q.discipline) = lower(NULLIF(btrim(:'p_discipline'), '')), TRUE)
  AND COALESCE(q.control_form = lower(NULLIF(btrim(:'p_control'), '')), TRUE)
  AND COALESCE(q.grade = ANY (regexp_split_to_array(NULLIF(btrim(:'p_grades'), ''), '\s*,\s*')::int[]), TRUE);

SELECT fio AS "ФИО", grp AS "Группа", discipline AS "Дисциплина",
       control_form AS "Форма", semester_no AS "Семестр",
       CASE WHEN control_form = 'зачёт'
            THEN CASE WHEN grade >= 3 THEN 'зачтено' ELSE 'не зачтено' END
            ELSE grade::text END AS "Результат",
       attempt_no AS "Попытка", exam_date AS "Дата"
FROM tmp_q6
ORDER BY grp, fio, semester_no;

SELECT count(DISTINCT student_id) AS "Всего студентов" FROM tmp_q6;
\endif

-- =====================================================================
-- Запрос 6. Перечень преподавателей, принимающих (принимавших) экзамены
-- в указанных группах по указанным дисциплинам в указанном семестре.
-- Учитываются все попытки (включая пересдачи).
-- =====================================================================
\if :r6
\echo
\echo '=== Запрос 6. Экзаменаторы ==='
\prompt 'Группы через запятую (пусто - все): ' p_groups
\prompt 'Дисциплины через запятую (полные названия; пусто - все): ' p_disciplines
\prompt 'Семестр / начало периода (номер семестра; пусто - любой): ' p_sem_from
\prompt 'Конец периода (номер семестра; пусто - равен началу): ' p_sem_to

DROP TABLE IF EXISTS tmp_q7;
CREATE TEMP TABLE tmp_q7 AS
SELECT * FROM (
    SELECT t.id AS teacher_id,
           t.last_name || ' ' || t.first_name || COALESCE(' ' || t.middle_name, '') AS fio,
           ds.title AS discipline,
           ci.control_form,
           g.title  AS grp,
           ci.semester_no,
           er.id    AS exam_id
    FROM exam_result er
    JOIN teacher t          ON t.id  = er.teacher_id
    JOIN student s          ON s.id  = er.student_id
    JOIN study_group g      ON g.id  = s.group_id
    JOIN curriculum_item ci ON ci.id = er.curriculum_item_id
    JOIN discipline ds      ON ds.id = ci.discipline_id
) q
WHERE COALESCE(lower(q.grp) = ANY (regexp_split_to_array(lower(NULLIF(btrim(:'p_groups'), '')), '\s*,\s*')), TRUE)
  AND COALESCE(lower(q.discipline) = ANY (regexp_split_to_array(lower(NULLIF(btrim(:'p_disciplines'), '')), '\s*,\s*')), TRUE)
  AND COALESCE(q.semester_no >= NULLIF(:'p_sem_from', '')::int, TRUE)
  AND COALESCE(q.semester_no <= COALESCE(NULLIF(:'p_sem_to', '')::int, NULLIF(:'p_sem_from', '')::int), TRUE);

SELECT fio AS "ФИО", discipline AS "Дисциплина", control_form AS "Форма",
       string_agg(DISTINCT grp, ', ' ORDER BY grp) AS "Группы",
       semester_no AS "Семестр",
       count(*) AS "Принято работ"
FROM tmp_q7
GROUP BY teacher_id, fio, discipline, control_form, semester_no
ORDER BY fio, semester_no, discipline;

SELECT count(DISTINCT teacher_id) AS "Всего преподавателей" FROM tmp_q7;
\endif

-- =====================================================================
-- Запрос 7. Список студентов указанных групп, либо которым заданный
-- преподаватель поставил некоторую оценку за экзамен по определённым
-- дисциплинам в указанных семестрах за некоторый период.
-- =====================================================================
\if :r7
\echo
\echo '=== Запрос 7. Оценки у заданного преподавателя ==='
\prompt 'Фамилия преподавателя (пусто - любой): ' p_teacher
\prompt 'Группы через запятую (пусто - все): ' p_groups
\prompt 'Дисциплины через запятую (полные названия; пусто - все): ' p_disciplines
\prompt 'Оценки через запятую (напр. 2 или 4,5; для зачёта 5 = зачтено; пусто - любая): ' p_grades
\prompt 'Семестр / начало периода (номер семестра; пусто - любой): ' p_sem_from
\prompt 'Конец периода (номер семестра; пусто - равен началу): ' p_sem_to
\prompt 'Дата экзамена с (ГГГГ-ММ-ДД): ' p_date_from
\prompt 'Дата экзамена по (ГГГГ-ММ-ДД): ' p_date_to

DROP TABLE IF EXISTS tmp_q8;
CREATE TEMP TABLE tmp_q8 AS
SELECT * FROM (
    SELECT s.id AS student_id,
           s.last_name || ' ' || s.first_name || COALESCE(' ' || s.middle_name, '') AS fio,
           g.title  AS grp,
           ds.title AS discipline,
           ci.control_form,
           ci.semester_no,
           er.grade, er.attempt_no, er.exam_date,
           t.last_name AS teacher_last_name,
           t.last_name || ' ' || t.first_name AS teacher_fio
    FROM exam_result er
    JOIN student s          ON s.id  = er.student_id
    JOIN study_group g      ON g.id  = s.group_id
    JOIN teacher t          ON t.id  = er.teacher_id
    JOIN curriculum_item ci ON ci.id = er.curriculum_item_id
    JOIN discipline ds      ON ds.id = ci.discipline_id
) q
WHERE COALESCE(lower(q.teacher_last_name) = lower(NULLIF(btrim(:'p_teacher'), '')), TRUE)
  AND COALESCE(lower(q.grp) = ANY (regexp_split_to_array(lower(NULLIF(btrim(:'p_groups'), '')), '\s*,\s*')), TRUE)
  AND COALESCE(lower(q.discipline) = ANY (regexp_split_to_array(lower(NULLIF(btrim(:'p_disciplines'), '')), '\s*,\s*')), TRUE)
  AND COALESCE(q.grade = ANY (regexp_split_to_array(NULLIF(btrim(:'p_grades'), ''), '\s*,\s*')::int[]), TRUE)
  AND COALESCE(q.semester_no >= NULLIF(:'p_sem_from', '')::int, TRUE)
  AND COALESCE(q.semester_no <= COALESCE(NULLIF(:'p_sem_to', '')::int, NULLIF(:'p_sem_from', '')::int), TRUE)
  AND COALESCE(q.exam_date >= NULLIF(:'p_date_from', '')::date, TRUE)
  AND COALESCE(q.exam_date <= NULLIF(:'p_date_to', '')::date, TRUE);

SELECT fio AS "ФИО студента", grp AS "Группа", discipline AS "Дисциплина",
       control_form AS "Форма", semester_no AS "Семестр",
       CASE WHEN control_form = 'зачёт'
            THEN CASE WHEN grade >= 3 THEN 'зачтено' ELSE 'не зачтено' END
            ELSE grade::text END AS "Результат",
       attempt_no AS "Попытка", exam_date AS "Дата", teacher_fio AS "Преподаватель"
FROM tmp_q8
ORDER BY grp, fio, exam_date;

SELECT count(DISTINCT student_id) AS "Всего студентов", count(*) AS "Всего оценок" FROM tmp_q8;
\endif

-- =====================================================================
-- Запрос 8. Список студентов и тем дипломных работ, выполняемых ими
-- на указанной кафедре либо у указанного преподавателя.
-- Кафедра руководителя - любая из кафедр, где у него есть должность.
-- =====================================================================
\if :r8
\echo
\echo '=== Запрос 8. Дипломные работы ==='
\prompt 'Кафедра (полное название; пусто - любая): ' p_department
\prompt 'Фамилия руководителя (пусто - любой): ' p_teacher

DROP TABLE IF EXISTS tmp_q9;
CREATE TEMP TABLE tmp_q9 AS
SELECT s.id AS student_id,
       d.id AS diploma_id,
       s.last_name || ' ' || s.first_name || COALESCE(' ' || s.middle_name, '') AS fio,
       g.title AS grp,
       d.topic,
       t.last_name || ' ' || t.first_name || COALESCE(' ' || t.middle_name, '') AS supervisor,
       d.defense_date,
       d.grade
FROM diploma d
JOIN student s     ON s.diploma_id = d.id
JOIN study_group g ON g.id = s.group_id
JOIN teacher t     ON t.id = d.supervisor_id
WHERE COALESCE(lower(t.last_name) = lower(NULLIF(btrim(:'p_teacher'), '')), TRUE)
  AND (NULLIF(btrim(:'p_department'), '') IS NULL
       OR EXISTS (SELECT 1
                  FROM teacher_position tp
                  JOIN department dp ON dp.id = tp.department_id
                  WHERE tp.teacher_id = t.id
                    AND lower(dp.title) = lower(btrim(:'p_department'))));

SELECT fio AS "Студент", grp AS "Группа", topic AS "Тема дипломной работы",
       supervisor AS "Руководитель", defense_date AS "Защита", grade AS "Оценка"
FROM tmp_q9
ORDER BY topic, fio;

SELECT count(DISTINCT student_id) AS "Всего студентов", count(DISTINCT diploma_id) AS "Всего работ" FROM tmp_q9;
\endif

-- =====================================================================
-- Запрос 9. Список руководителей дипломных работ с указанной кафедры
-- либо факультета полностью и раздельно по категориям преподавателей.
-- =====================================================================
\if :r9
\echo
\echo '=== Запрос 9. Руководители дипломных работ ==='
\prompt 'Кафедра (полное название; пусто - не задана): ' p_department
\prompt 'Факультет (полное название; пусто - любой): ' p_faculty
\prompt 'Категории через запятую (ассистент, старший преподаватель, доцент, профессор; пусто - все): ' p_categories

DROP TABLE IF EXISTS tmp_q10;
CREATE TEMP TABLE tmp_q10 AS
SELECT t.id AS teacher_id,
       t.last_name || ' ' || t.first_name || COALESCE(' ' || t.middle_name, '') AS fio,
       tp.category,
       dp.title AS department,
       d.id AS diploma_id,
       s.id AS student_id
FROM diploma d
JOIN teacher t           ON t.id = d.supervisor_id
JOIN teacher_position tp ON tp.teacher_id = t.id
JOIN department dp       ON dp.id = tp.department_id
JOIN faculty f           ON f.id = dp.faculty_id
LEFT JOIN student s      ON s.diploma_id = d.id
WHERE COALESCE(lower(dp.title) = lower(NULLIF(btrim(:'p_department'), '')), TRUE)
  AND COALESCE(lower(f.title)  = lower(NULLIF(btrim(:'p_faculty'), '')), TRUE)
  AND COALESCE(lower(tp.category) = ANY (regexp_split_to_array(lower(NULLIF(btrim(:'p_categories'), '')), '\s*,\s*')), TRUE);

SELECT category AS "Категория", fio AS "Руководитель", department AS "Кафедра",
       count(DISTINCT diploma_id) AS "Работ",
       count(DISTINCT student_id) AS "Студентов"
FROM tmp_q10
GROUP BY category, teacher_id, fio, department
ORDER BY CASE category WHEN 'профессор' THEN 1 WHEN 'доцент' THEN 2
                       WHEN 'старший преподаватель' THEN 3 ELSE 4 END,
         fio;

SELECT category AS "Категория", count(DISTINCT teacher_id) AS "Руководителей"
FROM tmp_q10
GROUP BY category
ORDER BY CASE category WHEN 'профессор' THEN 1 WHEN 'доцент' THEN 2
                       WHEN 'старший преподаватель' THEN 3 ELSE 4 END;

SELECT count(DISTINCT teacher_id) AS "Всего руководителей" FROM tmp_q10;
\endif

-- =====================================================================
-- Запрос 10. Нагрузка преподавателей: дисциплины и часы, объём по видам
-- занятий и общая нагрузка в указанном семестре - для конкретного
-- преподавателя либо для преподавателей указанной кафедры
-- (нагрузка, выполняемая по поручению этой кафедры).
-- =====================================================================
\if :r10
\echo
\echo '=== Запрос 10. Нагрузка преподавателей ==='
\prompt 'Фамилия преподавателя (пусто - не задан): ' p_teacher
\prompt 'Кафедра (полное название; пусто - любая): ' p_department
\prompt 'Семестр (номер семестра; пусто - любой): ' p_semester

DROP TABLE IF EXISTS tmp_q11;
CREATE TEMP TABLE tmp_q11 AS
SELECT t.id AS teacher_id,
       t.last_name || ' ' || t.first_name || COALESCE(' ' || t.middle_name, '') AS fio,
       dp.title AS department,
       ds.title AS discipline,
       g.title  AS grp,
       ci.semester_no,
       lt.title AS lesson_type,
       tl.hours
FROM teaching_load tl
JOIN teaching_assignment ta ON ta.id = tl.assignment_id
JOIN teacher t              ON t.id  = tl.teacher_id
JOIN department dp          ON dp.id = ta.department_id
JOIN study_group g          ON g.id  = ta.group_id
JOIN curriculum_item ci     ON ci.id = ta.curriculum_item_id
JOIN discipline ds          ON ds.id = ci.discipline_id
JOIN lesson_type lt         ON lt.id = tl.lesson_type_id
WHERE COALESCE(lower(t.last_name) = lower(NULLIF(btrim(:'p_teacher'), '')), TRUE)
  AND COALESCE(lower(dp.title)    = lower(NULLIF(btrim(:'p_department'), '')), TRUE)
  AND COALESCE(ci.semester_no = NULLIF(:'p_semester', '')::int, TRUE);

\echo '--- Дисциплины и количество часов ---'
SELECT fio AS "Преподаватель", discipline AS "Дисциплина", grp AS "Группа",
       semester_no AS "Семестр", sum(hours) AS "Часов"
FROM tmp_q11
GROUP BY teacher_id, fio, discipline, grp, semester_no
ORDER BY fio, semester_no, discipline, grp;

\echo '--- Объём по видам занятий ---'
SELECT fio AS "Преподаватель", lesson_type AS "Вид занятий", sum(hours) AS "Часов"
FROM tmp_q11
GROUP BY teacher_id, fio, lesson_type
ORDER BY fio, lesson_type;

\echo '--- Общая нагрузка ---'
SELECT COALESCE(fio, 'ИТОГО по выборке') AS "Преподаватель", sum(hours) AS "Всего часов"
FROM tmp_q11
GROUP BY ROLLUP ((teacher_id, fio))
ORDER BY (fio IS NULL), fio;
\endif

-- =====================================================================
-- Запрос 11. Статистика по студентам (пол, средний возраст, процент
-- получающих стипендию) для указанной группы либо курса.
-- Строка «Все» - итог по выборке. Учитываются обучающиеся студенты.
-- =====================================================================
\if :r11
\echo
\echo '=== Запрос 11. Статистика по студентам ==='
\prompt 'Группы через запятую (напр. ПИ-231; пусто - не задано): ' p_groups
\prompt 'Факультет (полное название; пусто - любой): ' p_faculty
\prompt 'Курсы через запятую (напр. 4; пусто - любой): ' p_courses

SELECT COALESCE(q.gender, 'Все')                                         AS "Пол",
       count(*)                                                          AS "Студентов",
       round(avg(q.age), 1)                                              AS "Средний возраст",
       count(*) FILTER (WHERE q.scholarship > 0)                         AS "Со стипендией",
       round(100.0 * count(*) FILTER (WHERE q.scholarship > 0) / count(*), 1) AS "% со стипендией"
FROM (
    SELECT s.gender,
           EXTRACT(YEAR FROM age(CURRENT_DATE, s.birth_date))::int AS age,
           s.scholarship, s.status,
           g.title AS grp, f.title AS faculty,
           :course_expr AS course
    FROM student s
    JOIN study_group g ON g.id = s.group_id
    JOIN faculty f     ON f.id = g.faculty_id
    JOIN curriculum c  ON c.id = g.curriculum_id
) q
WHERE q.status IN ('учится', 'академический отпуск')
  AND COALESCE(lower(q.grp) = ANY (regexp_split_to_array(lower(NULLIF(btrim(:'p_groups'), '')), '\s*,\s*')), TRUE)
  AND COALESCE(lower(q.faculty) = lower(NULLIF(btrim(:'p_faculty'), '')), TRUE)
  AND COALESCE(q.course = ANY (regexp_split_to_array(NULLIF(btrim(:'p_courses'), ''), '\s*,\s*')::int[]), TRUE)
GROUP BY ROLLUP (q.gender)
ORDER BY (q.gender IS NULL), q.gender;
\endif

-- =====================================================================
-- Запрос 12. Преподаватели указанной кафедры либо факультета,
-- сгруппированные по должности (профессор, доцент, ассистент...) со
-- средним размером зарплаты для каждой группы.
-- Совместитель выводится по строке на каждую должность.
-- =====================================================================
\if :r12
\echo
\echo '=== Запрос 12. Преподаватели по должностям ==='
\prompt 'Кафедра (полное название; пусто - не задана): ' p_department
\prompt 'Факультет (полное название; пусто - любой): ' p_faculty

DROP TABLE IF EXISTS tmp_q_pos;
CREATE TEMP TABLE tmp_q_pos AS
SELECT t.id AS teacher_id,
       t.last_name || ' ' || t.first_name || COALESCE(' ' || t.middle_name, '') AS fio,
       tp.category, d.title AS department, tp.salary
FROM teacher t
JOIN teacher_position tp ON tp.teacher_id = t.id
JOIN department d        ON d.id = tp.department_id
JOIN faculty f           ON f.id = d.faculty_id
WHERE COALESCE(lower(d.title) = lower(NULLIF(btrim(:'p_department'), '')), TRUE)
  AND COALESCE(lower(f.title) = lower(NULLIF(btrim(:'p_faculty'), '')), TRUE);

SELECT category AS "Должность", fio AS "ФИО", department AS "Кафедра", salary AS "Зарплата",
       round(avg(salary) OVER (PARTITION BY category), 2) AS "Средняя зарплата должности"
FROM tmp_q_pos
ORDER BY CASE category WHEN 'профессор' THEN 1 WHEN 'доцент' THEN 2
                       WHEN 'старший преподаватель' THEN 3 ELSE 4 END, fio;

SELECT category AS "Должность", count(DISTINCT teacher_id) AS "Преподавателей",
       round(avg(salary), 2) AS "Средняя зарплата"
FROM tmp_q_pos
GROUP BY category
ORDER BY CASE category WHEN 'профессор' THEN 1 WHEN 'доцент' THEN 2
                       WHEN 'старший преподаватель' THEN 3 ELSE 4 END;
\endif

-- =====================================================================
-- Запрос 13. Студенты и руководители их дипломных работ для указанной
-- кафедры либо факультета. Кафедра - любая из кафедр руководителя
-- (где у него есть должность), факультет - факультет группы студента.
-- =====================================================================
\if :r13
\echo
\echo '=== Запрос 13. Студенты и руководители дипломов ==='
\prompt 'Кафедра руководителя (полное название; пусто - любая): ' p_department
\prompt 'Факультет студента (полное название; пусто - любой): ' p_faculty

DROP TABLE IF EXISTS tmp_q_dipl;
CREATE TEMP TABLE tmp_q_dipl AS
SELECT s.id AS student_id,
       s.last_name || ' ' || s.first_name || COALESCE(' ' || s.middle_name, '') AS student,
       g.title AS grp,
       t.last_name || ' ' || t.first_name || COALESCE(' ' || t.middle_name, '') AS supervisor,
       d.topic
FROM diploma d
JOIN student s     ON s.diploma_id = d.id
JOIN study_group g ON g.id = s.group_id
JOIN faculty f     ON f.id = g.faculty_id
JOIN teacher t     ON t.id = d.supervisor_id
WHERE COALESCE(lower(f.title) = lower(NULLIF(btrim(:'p_faculty'), '')), TRUE)
  AND (NULLIF(btrim(:'p_department'), '') IS NULL
       OR EXISTS (SELECT 1
                  FROM teacher_position tp
                  JOIN department dp ON dp.id = tp.department_id
                  WHERE tp.teacher_id = t.id
                    AND lower(dp.title) = lower(btrim(:'p_department'))));

SELECT student AS "Студент", grp AS "Группа", supervisor AS "Руководитель", topic AS "Тема работы"
FROM tmp_q_dipl
ORDER BY supervisor, student;

SELECT count(*) AS "Всего студентов" FROM tmp_q_dipl;
\endif


DROP TABLE IF EXISTS tmp_q2, tmp_q3, tmp_q4, tmp_q5, tmp_q6, tmp_q7, tmp_q8, tmp_q9, tmp_q10, tmp_q11,
                     tmp_q_pos, tmp_q_dipl;
\echo
\echo 'Готово.'

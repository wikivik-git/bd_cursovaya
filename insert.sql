\set f_it     'Факультет информационных технологий'
\set f_ec     'Экономический факультет'
\set d_is     'Кафедра информационных систем'
\set d_pi     'Кафедра программной инженерии'
\set d_mg     'Кафедра менеджмента'
\set c_pi     'Программная инженерия (бакалавриат)'
\set c_ec     'Экономика (бакалавриат)'
\set g_pi1    'ПИ-231'
\set g_pi2    'ПИ-232'
\set g_ec1    'ЭК-231'
\set dis_inf  'Информатика'
\set dis_prog 'Программирование'
\set dis_db   'Базы данных'
\set dis_web  'Web-технологии'
\set dis_adm  'Администрирование баз данных'
\set dis_mg   'Менеджмент'
\set dis_mac  'Макроэкономика'
\set lt_lec   'Лекции'
\set lt_sem   'Семинары'
\set lt_lab   'Лабораторные работы'
\set lt_cons  'Консультации'
\set lt_kurs  'Курсовые работы'
\set t_kuz    'Кузнецова'
\set t_vol    'Волков'
\set t_sok    'Соколов'
\set t_tih    'Тихонова'
\set t_zay    'Зайцев'
\set t_gri    'Григорьев'
\set t_pop    'Попова'
\set top_sec  'Анализ защищённости корпоративной сети'
\set top_web  'Платформа для онлайн-курсов'
\set top_shop 'Учёт товарооборота малого предприятия'

BEGIN;

-- ---------------------------------------------------------------------
-- Справочники
-- ---------------------------------------------------------------------
INSERT INTO lesson_type (id, title) VALUES
    (nextval('lesson_type_seq'), :'lt_lec'),
    (nextval('lesson_type_seq'), :'lt_sem'),
    (nextval('lesson_type_seq'), :'lt_lab'),
    (nextval('lesson_type_seq'), :'lt_cons'),
    (nextval('lesson_type_seq'), :'lt_kurs');

INSERT INTO discipline (id, title) VALUES
    (nextval('discipline_seq'), :'dis_inf'),
    (nextval('discipline_seq'), :'dis_prog'),
    (nextval('discipline_seq'), :'dis_db'),
    (nextval('discipline_seq'), :'dis_web'),
    (nextval('discipline_seq'), :'dis_adm'),
    (nextval('discipline_seq'), :'dis_mg'),
    (nextval('discipline_seq'), :'dis_mac');

INSERT INTO faculty (id, title, dean) VALUES
    (nextval('faculty_seq'), :'f_it', 'Орлов Сергей Петрович'),
    (nextval('faculty_seq'), :'f_ec', 'Белова Ирина Николаевна');

INSERT INTO department (id, title, faculty_id)
SELECT nextval('department_seq'), v.title, f.id
FROM (VALUES (:'d_is', :'f_it'), (:'d_pi', :'f_it'), (:'d_mg', :'f_ec'))
     AS v(title, ftitle)
JOIN faculty f ON f.title = v.ftitle;

INSERT INTO curriculum (id, title, admission_year) VALUES
    (nextval('curriculum_seq'), :'c_pi', 2023),
    (nextval('curriculum_seq'), :'c_ec', 2023);

INSERT INTO study_group (id, title, faculty_id, curriculum_id)
SELECT nextval('study_group_seq'), v.gtitle, f.id, c.id
FROM (VALUES (:'g_pi1', :'f_it', :'c_pi'),
             (:'g_pi2', :'f_it', :'c_pi'),
             (:'g_ec1', :'f_ec', :'c_ec'))
     AS v(gtitle, ftitle, ctitle)
JOIN faculty f    ON f.title = v.ftitle
JOIN curriculum c ON c.title = v.ctitle AND c.admission_year = 2023;

-- ---------------------------------------------------------------------
-- Учебный план (набор 2023 года) и часы по видам занятий
-- ---------------------------------------------------------------------
INSERT INTO curriculum_item (id, curriculum_id, discipline_id, semester_no, control_form)
SELECT nextval('curriculum_item_seq'), c.id, d.id, v.sem, v.form
FROM (VALUES
    (:'c_pi', :'dis_inf',  1, 'зачёт'),
    (:'c_pi', :'dis_prog', 1, 'экзамен'),
    (:'c_pi', :'dis_db',   3, 'экзамен'),
    (:'c_pi', :'dis_web',  4, 'зачёт'),
    (:'c_pi', :'dis_adm',  5, 'экзамен'),
    (:'c_ec', :'dis_mg',   1, 'экзамен'),
    (:'c_ec', :'dis_mac',  2, 'зачёт'),
    (:'c_ec', :'dis_mg',   3, 'зачёт')
) AS v(ctitle, dtitle, sem, form)
JOIN curriculum c ON c.title = v.ctitle AND c.admission_year = 2023
JOIN discipline d ON d.title = v.dtitle;

INSERT INTO curriculum_hours (id, curriculum_item_id, lesson_type_id, hours)
SELECT nextval('curriculum_hours_seq'), ci.id, lt.id, v.hours
FROM (VALUES
    (:'c_pi', :'dis_inf',  1, :'lt_lec', 18),
    (:'c_pi', :'dis_inf',  1, :'lt_sem', 18),
    (:'c_pi', :'dis_prog', 1, :'lt_lec', 36),
    (:'c_pi', :'dis_prog', 1, :'lt_lab', 54),
    (:'c_pi', :'dis_db',   3, :'lt_lec', 36),
    (:'c_pi', :'dis_db',   3, :'lt_lab', 54),
    (:'c_pi', :'dis_web',  4, :'lt_lec', 18),
    (:'c_pi', :'dis_web',  4, :'lt_lab', 36),
    (:'c_pi', :'dis_adm',  5, :'lt_lec', 36),
    (:'c_pi', :'dis_adm',  5, :'lt_lab', 36),
    (:'c_ec', :'dis_mg',   1, :'lt_lec', 36),
    (:'c_ec', :'dis_mg',   1, :'lt_sem', 36),
    (:'c_ec', :'dis_mac',  2, :'lt_lec', 18),
    (:'c_ec', :'dis_mac',  2, :'lt_sem', 18),
    (:'c_ec', :'dis_mg',   3, :'lt_lec', 18),
    (:'c_ec', :'dis_mg',   3, :'lt_sem', 18)
) AS v(ctitle, dtitle, sem, ltitle, hours)
JOIN curriculum c       ON c.title = v.ctitle AND c.admission_year = 2023
JOIN discipline d       ON d.title = v.dtitle
JOIN curriculum_item ci ON ci.curriculum_id = c.id AND ci.discipline_id = d.id
                       AND ci.semester_no = v.sem
JOIN lesson_type lt     ON lt.title = v.ltitle;

-- ---------------------------------------------------------------------
-- Преподаватели и должности
-- ---------------------------------------------------------------------
INSERT INTO teacher (id, first_name, last_name, middle_name, gender, birth_date, children_count,
                     is_postgraduate, academic_title, candidate_defense_date, doctor_defense_date) VALUES
    (nextval('teacher_seq'), 'Елена',   'Кузнецова', 'Викторовна', 'Ж', '1980-09-03', 1, 0, 'доцент',    '2008-05-30', NULL),
    (nextval('teacher_seq'), 'Игорь',   'Волков',    'Николаевич', 'М', '1968-11-27', 3, 0, 'профессор', '1998-04-10', '2009-12-02'),
    (nextval('teacher_seq'), 'Дмитрий', 'Соколов',   'Андреевич',  'М', '1971-04-12', 2, 0, 'профессор', '2001-06-20', '2012-11-15'),
    (nextval('teacher_seq'), 'Галина',  'Тихонова',  'Петровна',   'Ж', '1976-02-18', 1, 0, NULL,        NULL,         NULL),
    (nextval('teacher_seq'), 'Максим',  'Зайцев',    'Олегович',   'М', '1995-03-10', 0, 1, NULL,        NULL,         NULL),
    (nextval('teacher_seq'), 'Алексей', 'Григорьев', 'Борисович',  'М', '1975-07-19', 1, 0, 'доцент',    '2010-02-11', NULL),
    (nextval('teacher_seq'), 'Марина',  'Попова',    'Алексеевна', 'Ж', '1983-05-02', 2, 0, NULL,        NULL,         NULL);

-- Кузнецова работает на двух кафедрах (совместитель): две должности
INSERT INTO teacher_position (id, teacher_id, department_id, category, salary, is_main, hire_date)
SELECT nextval('teacher_position_seq'), t.id, d.id, v.category, v.salary, v.is_main, v.hire::date
FROM (VALUES
    (:'t_kuz', :'d_is', 'доцент',                40000, 1, '2015-09-01'),
    (:'t_kuz', :'d_pi', 'доцент',                88000, 0, '2019-09-01'),
    (:'t_vol', :'d_is', 'профессор',            140000, 1, '2005-09-01'),
    (:'t_sok', :'d_pi', 'профессор',            135000, 1, '2008-09-01'),
    (:'t_tih', :'d_pi', 'старший преподаватель', 70000, 1, '2012-09-01'),
    (:'t_zay', :'d_is', 'ассистент',             45000, 1, '2023-09-01'),
    (:'t_gri', :'d_mg', 'доцент',                80000, 1, '2014-09-01'),
    (:'t_pop', :'d_mg', 'старший преподаватель', 65000, 1, '2017-09-01')
) AS v(tlast, dtitle, category, salary, is_main, hire)
JOIN teacher t    ON t.last_name = v.tlast
JOIN department d ON d.title = v.dtitle;

-- ---------------------------------------------------------------------
-- Дипломные работы (работу «Платформа для онлайн-курсов» выполняют двое студентов)
-- ---------------------------------------------------------------------
INSERT INTO diploma (id, topic, supervisor_id, defense_date, grade)
SELECT nextval('diploma_seq'), v.topic, t.id, NULL, NULL
FROM (VALUES (:'top_sec', :'t_vol'),
             (:'top_web', :'t_kuz'),
             (:'top_shop', :'t_gri'))
     AS v(topic, tlast)
JOIN teacher t ON t.last_name = v.tlast;

-- ---------------------------------------------------------------------
-- Студенты (10 человек, 3 группы)
-- ---------------------------------------------------------------------
INSERT INTO student (id, first_name, last_name, middle_name, record_book_no, birth_date, gender,
                     children_count, scholarship, is_budget, status, group_id, diploma_id)
SELECT nextval('student_seq'), v.fname, v.lname, v.mname, v.rb, v.bd::date, v.gender,
       v.kids, v.sch, v.budget, v.status, g.id, dp.id
FROM (VALUES
    ('Кирилл',    'Рогов',     'Николаевич',  'RB-2023-01', '2004-03-11', 'М', 0, 5200, 1, 'учится',              :'g_pi1', :'top_sec'),
    ('Никита',    'Ильин',     'Олегович',    'RB-2023-02', '2004-07-02', 'М', 0,    0, 1, 'учится',              :'g_pi1', NULL),
    ('София',     'Воробьёва', 'Евгеньевна',  'RB-2023-03', '2005-01-20', 'Ж', 0,    0, 0, 'учится',              :'g_pi1', NULL),
    ('Вера',      'Титова',    'Владимировна','RB-2023-04', '2004-10-05', 'Ж', 1,    0, 1, 'учится',              :'g_pi1', NULL),
    ('Дарья',     'Смирнова',  'Ивановна',    'RB-2023-05', '2004-05-17', 'Ж', 0, 3500, 1, 'учится',              :'g_pi2', :'top_web'),
    ('Екатерина', 'Павлова',   'Олеговна',    'RB-2023-06', '2005-02-08', 'Ж', 0,    0, 1, 'учится',              :'g_pi2', :'top_web'),
    ('Виктория',  'Жукова',    'Дмитриевна',  'RB-2023-07', '2004-09-30', 'Ж', 0,    0, 1, 'учится',              :'g_pi2', NULL),
    ('Роман',     'Назаров',   'Андреевич',   'RB-2023-08', '2004-04-22', 'М', 0, 3200, 1, 'учится',              :'g_ec1', :'top_shop'),
    ('Александр', 'Гусев',     'Евгеньевич',  'RB-2023-09', '2003-12-01', 'М', 0, 4000, 1, 'академический отпуск', :'g_ec1', NULL),
    ('Егор',      'Петров',    'Игоревич',    'RB-2023-10', '2005-08-14', 'М', 0,    0, 0, 'отчислен',            :'g_ec1', NULL)
) AS v(fname, lname, mname, rb, bd, gender, kids, sch, budget, status, gtitle, topic)
JOIN study_group g   ON g.title = v.gtitle
LEFT JOIN diploma dp ON dp.topic = v.topic;


-- Учебные поручения кафедр: кафедра + группа + строка плана.
-- Одна строка VALUES создаёт поручение всем группам, у которых есть такая строка плана.
INSERT INTO teaching_assignment (id, department_id, group_id, curriculum_item_id)
SELECT nextval('teaching_assignment_seq'), d.id, g.id, ci.id
FROM (VALUES
    (:'d_pi', :'dis_inf',  1),
    (:'d_pi', :'dis_prog', 1),
    (:'d_is', :'dis_db',   3),
    (:'d_pi', :'dis_web',  4),
    (:'d_is', :'dis_adm',  5),
    (:'d_mg', :'dis_mg',   1),
    (:'d_mg', :'dis_mac',  2),
    (:'d_mg', :'dis_mg',   3)
) AS v(dtitle, disc, sem)
JOIN department d       ON d.title = v.dtitle
JOIN discipline ds      ON ds.title = v.disc
JOIN study_group g      ON g.title IN (:'g_pi1', :'g_pi2', :'g_ec1')
JOIN curriculum_item ci ON ci.curriculum_id = g.curriculum_id
                       AND ci.discipline_id = ds.id AND ci.semester_no = v.sem;


-- Нагрузка преподавателей: преподаватель работает на кафедре поручения.
INSERT INTO teaching_load (id, assignment_id, teacher_id, lesson_type_id, hours)
SELECT nextval('teaching_load_seq'), ta.id, t.id, lt.id, v.hours
FROM (VALUES
    (:'d_pi', :'dis_inf',  1, :'t_tih', :'lt_lec', 18),
    (:'d_pi', :'dis_inf',  1, :'t_tih', :'lt_sem', 18),
    (:'d_pi', :'dis_prog', 1, :'t_sok', :'lt_lec', 36),
    (:'d_pi', :'dis_prog', 1, :'t_tih', :'lt_lab', 27),
    (:'d_pi', :'dis_prog', 1, :'t_kuz', :'lt_lab', 27),
    (:'d_is', :'dis_db',   3, :'t_vol', :'lt_lec', 36),
    (:'d_is', :'dis_db',   3, :'t_zay', :'lt_lab', 27),
    (:'d_is', :'dis_db',   3, :'t_kuz', :'lt_lab', 27),
    (:'d_pi', :'dis_web',  4, :'t_kuz', :'lt_lec', 18),
    (:'d_pi', :'dis_web',  4, :'t_tih', :'lt_lab', 36),
    (:'d_is', :'dis_adm',  5, :'t_zay', :'lt_lec', 36),
    (:'d_is', :'dis_adm',  5, :'t_zay', :'lt_lab', 36),
    (:'d_mg', :'dis_mg',   1, :'t_gri', :'lt_lec', 36),
    (:'d_mg', :'dis_mg',   1, :'t_pop', :'lt_sem', 36),
    (:'d_mg', :'dis_mac',  2, :'t_gri', :'lt_lec', 18),
    (:'d_mg', :'dis_mac',  2, :'t_pop', :'lt_sem', 18),
    (:'d_mg', :'dis_mg',   3, :'t_pop', :'lt_lec', 18),
    (:'d_mg', :'dis_mg',   3, :'t_gri', :'lt_sem', 18)
) AS v(dtitle, disc, sem, tlast, ltitle, hours)
JOIN department d       ON d.title = v.dtitle
JOIN discipline ds      ON ds.title = v.disc
JOIN study_group g      ON g.title IN (:'g_pi1', :'g_pi2', :'g_ec1')
JOIN curriculum_item ci ON ci.curriculum_id = g.curriculum_id
                       AND ci.discipline_id = ds.id AND ci.semester_no = v.sem
JOIN teaching_assignment ta ON ta.department_id = d.id AND ta.group_id = g.id
                           AND ta.curriculum_item_id = ci.id
JOIN teacher t      ON t.last_name = v.tlast
JOIN lesson_type lt ON lt.title = v.ltitle;

-- ---------------------------------------------------------------------
-- Результаты экзаменов и зачётов за завершённые семестры (первая попытка).
-- Оценка детерминирована (зависит от номеров студента и строки плана).
-- Экзаменатор - первый преподаватель, ведущий эту строку плана в группе.
-- Для зачёта: 5 = «зачтено», 2 = «не зачтено». Отчисленный имеет результаты за 1-2 семестры.
-- ---------------------------------------------------------------------
INSERT INTO exam_result (id, student_id, curriculum_item_id, attempt_no, teacher_id, grade, exam_date)
SELECT nextval('exam_result_seq'), s.id, ci.id, 1,
       (SELECT tl.teacher_id
          FROM teaching_load tl
          JOIN teaching_assignment ta ON ta.id = tl.assignment_id
         WHERE ta.group_id = s.group_id AND ta.curriculum_item_id = ci.id
         ORDER BY tl.id LIMIT 1),
       CASE WHEN ci.control_form = 'зачёт'
            THEN CASE WHEN (s.id + ci.id) % 5 = 0 THEN 2 ELSE 5 END
            ELSE 2 + (s.id * 7 + ci.id) % 4 END,
       CASE WHEN ci.semester_no % 2 = 1
            THEN make_date(c.admission_year + (ci.semester_no + 1) / 2, 1, 12 + ci.id % 12)
            ELSE make_date(c.admission_year + ci.semester_no / 2, 6, 12 + ci.id % 12) END
FROM student s
JOIN study_group g      ON g.id = s.group_id
JOIN curriculum c       ON c.id = g.curriculum_id
JOIN curriculum_item ci ON ci.curriculum_id = c.id
WHERE NOT (s.status = 'отчислен' AND ci.semester_no > 2);

-- Пересдачи: вторая попытка у каждой неудачной первой (кроме отчисленного)
INSERT INTO exam_result (id, student_id, curriculum_item_id, attempt_no, teacher_id, grade, exam_date)
SELECT nextval('exam_result_seq'), er.student_id, er.curriculum_item_id, 2, er.teacher_id,
       CASE WHEN ci.control_form = 'зачёт' THEN 5 ELSE 4 END,
       er.exam_date + 30
FROM exam_result er
JOIN student s          ON s.id = er.student_id
JOIN curriculum_item ci ON ci.id = er.curriculum_item_id
WHERE er.attempt_no = 1 AND er.grade = 2 AND s.status <> 'отчислен';

COMMIT;

-- ---------------------------------------------------------------------
-- Сводка по загруженным данным
-- ---------------------------------------------------------------------
SELECT 'faculty' AS tbl, count(*) FROM faculty
UNION ALL SELECT 'department', count(*) FROM department
UNION ALL SELECT 'study_group', count(*) FROM study_group
UNION ALL SELECT 'student', count(*) FROM student
UNION ALL SELECT 'diploma', count(*) FROM diploma
UNION ALL SELECT 'teacher', count(*) FROM teacher
UNION ALL SELECT 'teacher_position', count(*) FROM teacher_position
UNION ALL SELECT 'discipline', count(*) FROM discipline
UNION ALL SELECT 'lesson_type', count(*) FROM lesson_type
UNION ALL SELECT 'curriculum', count(*) FROM curriculum
UNION ALL SELECT 'curriculum_item', count(*) FROM curriculum_item
UNION ALL SELECT 'curriculum_hours', count(*) FROM curriculum_hours
UNION ALL SELECT 'teaching_assignment', count(*) FROM teaching_assignment
UNION ALL SELECT 'teaching_load', count(*) FROM teaching_load
UNION ALL SELECT 'exam_result', count(*) FROM exam_result;
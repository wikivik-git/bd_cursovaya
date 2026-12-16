--Последовательности для первичных ключей
CREATE SEQUENCE faculty_seq             START 1;
CREATE SEQUENCE department_seq          START 1;
CREATE SEQUENCE curriculum_seq          START 1;
CREATE SEQUENCE study_group_seq         START 1;
CREATE SEQUENCE teacher_seq             START 1;
CREATE SEQUENCE diploma_seq             START 1;
CREATE SEQUENCE student_seq             START 1;
CREATE SEQUENCE teacher_position_seq    START 1;
CREATE SEQUENCE discipline_seq          START 1;
CREATE SEQUENCE lesson_type_seq         START 1;
CREATE SEQUENCE curriculum_item_seq     START 1;
CREATE SEQUENCE curriculum_hours_seq    START 1;
CREATE SEQUENCE teaching_assignment_seq START 1;
CREATE SEQUENCE teaching_load_seq       START 1;
CREATE SEQUENCE exam_result_seq         START 1;

-- ---------------------------------------------------------------------
--Таблицы
-- ---------------------------------------------------------------------

-- Структура вуза
CREATE TABLE faculty (
    id     INTEGER      PRIMARY KEY DEFAULT nextval('faculty_seq'),
    title  VARCHAR(100) NOT NULL,
    dean   VARCHAR(150),
    CONSTRAINT uq_faculty_title UNIQUE (title)
);

CREATE TABLE department (
    id          INTEGER      PRIMARY KEY DEFAULT nextval('department_seq'),
    title       VARCHAR(100) NOT NULL,
    faculty_id  INTEGER      NOT NULL,
    CONSTRAINT fk_department_faculty FOREIGN KEY (faculty_id) REFERENCES faculty (id),
    CONSTRAINT uq_department_faculty_title UNIQUE (faculty_id, title)
);

CREATE TABLE curriculum (
    id              INTEGER      PRIMARY KEY DEFAULT nextval('curriculum_seq'),
    title           VARCHAR(100) NOT NULL,
    admission_year  SMALLINT     NOT NULL,
    CONSTRAINT uq_curriculum_title_year UNIQUE (title, admission_year)
);

CREATE TABLE study_group (
    id             INTEGER     PRIMARY KEY DEFAULT nextval('study_group_seq'),
    title          VARCHAR(20) NOT NULL,
    faculty_id     INTEGER     NOT NULL,
    curriculum_id  INTEGER     NOT NULL,
    CONSTRAINT uq_study_group_title UNIQUE (title),
    CONSTRAINT fk_study_group_faculty    FOREIGN KEY (faculty_id)    REFERENCES faculty (id),
    CONSTRAINT fk_study_group_curriculum FOREIGN KEY (curriculum_id) REFERENCES curriculum (id)
);

-- Преподаватели
CREATE TABLE teacher (
    id                      INTEGER      PRIMARY KEY DEFAULT nextval('teacher_seq'),
    first_name              VARCHAR(100) NOT NULL,
    last_name               VARCHAR(100) NOT NULL,
    middle_name             VARCHAR(100),
    gender                  CHAR(1)      NOT NULL,
    birth_date              DATE         NOT NULL,
    children_count          SMALLINT     NOT NULL DEFAULT 0,
    is_postgraduate         SMALLINT     NOT NULL DEFAULT 0,
    academic_title          VARCHAR(20),
    candidate_defense_date  DATE,
    doctor_defense_date     DATE,
    CONSTRAINT ck_teacher_gender        CHECK (gender IN ('М', 'Ж')),
    CONSTRAINT ck_teacher_children      CHECK (children_count >= 0),
    CONSTRAINT ck_teacher_postgraduate  CHECK (is_postgraduate IN (0, 1)),
    CONSTRAINT ck_teacher_title         CHECK (academic_title IN ('доцент', 'профессор')),
    CONSTRAINT ck_teacher_defense_order CHECK (
        doctor_defense_date IS NULL OR candidate_defense_date IS NULL
        OR doctor_defense_date >= candidate_defense_date)
);

CREATE TABLE teacher_position (
    id             INTEGER       PRIMARY KEY DEFAULT nextval('teacher_position_seq'),
    teacher_id     INTEGER       NOT NULL,
    department_id  INTEGER       NOT NULL,
    category       VARCHAR(30)   NOT NULL,
    salary         NUMERIC(10,2) NOT NULL,
    is_main        SMALLINT      NOT NULL DEFAULT 0,
    hire_date      DATE          NOT NULL,
    CONSTRAINT fk_position_teacher    FOREIGN KEY (teacher_id)    REFERENCES teacher (id),
    CONSTRAINT fk_position_department FOREIGN KEY (department_id) REFERENCES department (id),
    CONSTRAINT uq_position_teacher_department UNIQUE (teacher_id, department_id),
    CONSTRAINT ck_position_category CHECK (category IN
        ('ассистент', 'старший преподаватель', 'доцент', 'профессор')),
    CONSTRAINT ck_position_salary  CHECK (salary >= 0),
    CONSTRAINT ck_position_is_main CHECK (is_main IN (0, 1))
);

-- не более одной основной должности у преподавателя
CREATE UNIQUE INDEX uq_position_one_main ON teacher_position (teacher_id) WHERE is_main = 1;

-- Студенты
CREATE TABLE diploma (
    id             INTEGER      PRIMARY KEY DEFAULT nextval('diploma_seq'),
    topic          VARCHAR(255) NOT NULL,
    supervisor_id  INTEGER      NOT NULL,
    defense_date   DATE,
    grade          SMALLINT,
    CONSTRAINT fk_diploma_supervisor FOREIGN KEY (supervisor_id) REFERENCES teacher (id),
    CONSTRAINT ck_diploma_grade      CHECK (grade BETWEEN 2 AND 5),
    CONSTRAINT ck_diploma_grade_date CHECK (grade IS NULL OR defense_date IS NOT NULL)
);

CREATE TABLE student (
    id              INTEGER       PRIMARY KEY DEFAULT nextval('student_seq'),
    first_name      VARCHAR(100)  NOT NULL,
    last_name       VARCHAR(100)  NOT NULL,
    middle_name     VARCHAR(100),
    record_book_no  VARCHAR(30)   NOT NULL,
    birth_date      DATE          NOT NULL,
    gender          CHAR(1)       NOT NULL,
    children_count  SMALLINT      NOT NULL DEFAULT 0,
    scholarship     NUMERIC(10,2) NOT NULL DEFAULT 0,
    is_budget       SMALLINT      NOT NULL DEFAULT 1,
    status          VARCHAR(25)   NOT NULL DEFAULT 'учится',
    group_id        INTEGER       NOT NULL,
    diploma_id      INTEGER,
    CONSTRAINT uq_student_record_book UNIQUE (record_book_no),
    CONSTRAINT fk_student_group   FOREIGN KEY (group_id)   REFERENCES study_group (id),
    CONSTRAINT fk_student_diploma FOREIGN KEY (diploma_id) REFERENCES diploma (id),
    CONSTRAINT ck_student_gender      CHECK (gender IN ('М', 'Ж')),
    CONSTRAINT ck_student_children    CHECK (children_count >= 0),
    CONSTRAINT ck_student_scholarship CHECK (scholarship >= 0),
    CONSTRAINT ck_student_is_budget   CHECK (is_budget IN (0, 1)),
    CONSTRAINT ck_student_status      CHECK (status IN
        ('учится', 'академический отпуск', 'отчислен', 'выпускник'))
);

-- Учебный план
CREATE TABLE discipline (
    id     INTEGER      PRIMARY KEY DEFAULT nextval('discipline_seq'),
    title  VARCHAR(150) NOT NULL,
    CONSTRAINT uq_discipline_title UNIQUE (title)
);

CREATE TABLE lesson_type (
    id     INTEGER     PRIMARY KEY DEFAULT nextval('lesson_type_seq'),
    title  VARCHAR(50) NOT NULL,
    CONSTRAINT uq_lesson_type_title UNIQUE (title)
);

CREATE TABLE curriculum_item (
    id             INTEGER     PRIMARY KEY DEFAULT nextval('curriculum_item_seq'),
    curriculum_id  INTEGER     NOT NULL,
    discipline_id  INTEGER     NOT NULL,
    semester_no    SMALLINT    NOT NULL,
    control_form   VARCHAR(10) NOT NULL,
    CONSTRAINT fk_item_curriculum FOREIGN KEY (curriculum_id) REFERENCES curriculum (id),
    CONSTRAINT fk_item_discipline FOREIGN KEY (discipline_id) REFERENCES discipline (id),
    CONSTRAINT uq_item_curriculum_discipline_semester UNIQUE (curriculum_id, discipline_id, semester_no),
    CONSTRAINT ck_item_semester     CHECK (semester_no BETWEEN 1 AND 12),
    CONSTRAINT ck_item_control_form CHECK (control_form IN ('зачёт', 'экзамен'))
);

CREATE TABLE curriculum_hours (
    id                  INTEGER  PRIMARY KEY DEFAULT nextval('curriculum_hours_seq'),
    curriculum_item_id  INTEGER  NOT NULL,
    lesson_type_id      INTEGER  NOT NULL,
    hours               SMALLINT NOT NULL,
    CONSTRAINT fk_hours_item        FOREIGN KEY (curriculum_item_id) REFERENCES curriculum_item (id)
        ON DELETE CASCADE,
    CONSTRAINT fk_hours_lesson_type FOREIGN KEY (lesson_type_id)     REFERENCES lesson_type (id),
    CONSTRAINT uq_hours_item_lesson_type UNIQUE (curriculum_item_id, lesson_type_id),
    CONSTRAINT ck_hours_positive CHECK (hours > 0)
);

-- Учебный процесс
CREATE TABLE teaching_assignment (
    id                  INTEGER PRIMARY KEY DEFAULT nextval('teaching_assignment_seq'),
    department_id       INTEGER NOT NULL,
    group_id            INTEGER NOT NULL,
    curriculum_item_id  INTEGER NOT NULL,
    CONSTRAINT fk_assignment_department FOREIGN KEY (department_id)      REFERENCES department (id),
    CONSTRAINT fk_assignment_group      FOREIGN KEY (group_id)           REFERENCES study_group (id),
    CONSTRAINT fk_assignment_item       FOREIGN KEY (curriculum_item_id) REFERENCES curriculum_item (id),
    CONSTRAINT uq_assignment UNIQUE (department_id, group_id, curriculum_item_id)
);

CREATE TABLE teaching_load (
    id              INTEGER  PRIMARY KEY DEFAULT nextval('teaching_load_seq'),
    assignment_id   INTEGER  NOT NULL,
    teacher_id      INTEGER  NOT NULL,
    lesson_type_id  INTEGER  NOT NULL,
    hours           SMALLINT NOT NULL,
    CONSTRAINT fk_load_assignment  FOREIGN KEY (assignment_id)  REFERENCES teaching_assignment (id),
    CONSTRAINT fk_load_teacher     FOREIGN KEY (teacher_id)     REFERENCES teacher (id),
    CONSTRAINT fk_load_lesson_type FOREIGN KEY (lesson_type_id) REFERENCES lesson_type (id),
    CONSTRAINT uq_load UNIQUE (assignment_id, teacher_id, lesson_type_id),
    CONSTRAINT ck_load_hours CHECK (hours > 0)
);

CREATE TABLE exam_result (
    id                  INTEGER  PRIMARY KEY DEFAULT nextval('exam_result_seq'),
    student_id          INTEGER  NOT NULL,
    curriculum_item_id  INTEGER  NOT NULL,
    attempt_no          SMALLINT NOT NULL DEFAULT 1,
    teacher_id          INTEGER  NOT NULL,
    grade               SMALLINT NOT NULL,
    exam_date           DATE     NOT NULL,
    CONSTRAINT fk_exam_student FOREIGN KEY (student_id)         REFERENCES student (id),
    CONSTRAINT fk_exam_item    FOREIGN KEY (curriculum_item_id) REFERENCES curriculum_item (id),
    CONSTRAINT fk_exam_teacher FOREIGN KEY (teacher_id)         REFERENCES teacher (id),
    CONSTRAINT uq_exam_attempt UNIQUE (student_id, curriculum_item_id, attempt_no),
    CONSTRAINT ck_exam_attempt CHECK (attempt_no >= 1),
    -- экзамен: 2-5; зачёт: 5 = «зачтено», 2 = «не зачтено»
    CONSTRAINT ck_exam_grade   CHECK (grade BETWEEN 2 AND 5)
);

-- ---------------------------------------------------------------------
-- Привязка последовательностей к столбцам
-- ---------------------------------------------------------------------
ALTER SEQUENCE faculty_seq             OWNED BY faculty.id;
ALTER SEQUENCE department_seq          OWNED BY department.id;
ALTER SEQUENCE curriculum_seq          OWNED BY curriculum.id;
ALTER SEQUENCE study_group_seq         OWNED BY study_group.id;
ALTER SEQUENCE teacher_seq             OWNED BY teacher.id;
ALTER SEQUENCE diploma_seq             OWNED BY diploma.id;
ALTER SEQUENCE student_seq             OWNED BY student.id;
ALTER SEQUENCE teacher_position_seq    OWNED BY teacher_position.id;
ALTER SEQUENCE discipline_seq          OWNED BY discipline.id;
ALTER SEQUENCE lesson_type_seq         OWNED BY lesson_type.id;
ALTER SEQUENCE curriculum_item_seq     OWNED BY curriculum_item.id;
ALTER SEQUENCE curriculum_hours_seq    OWNED BY curriculum_hours.id;
ALTER SEQUENCE teaching_assignment_seq OWNED BY teaching_assignment.id;
ALTER SEQUENCE teaching_load_seq       OWNED BY teaching_load.id;
ALTER SEQUENCE exam_result_seq         OWNED BY exam_result.id;

-- ---------------------------------------------------------------------
-- Индексы по внешним ключам и частым фильтрам
-- ---------------------------------------------------------------------
CREATE INDEX ix_study_group_faculty     ON study_group (faculty_id);
CREATE INDEX ix_study_group_curriculum  ON study_group (curriculum_id);
CREATE INDEX ix_student_group           ON student (group_id);
CREATE INDEX ix_student_diploma         ON student (diploma_id);
CREATE INDEX ix_student_birth_date      ON student (birth_date);
CREATE INDEX ix_diploma_supervisor      ON diploma (supervisor_id);
CREATE INDEX ix_teacher_birth_date      ON teacher (birth_date);
CREATE INDEX ix_position_department     ON teacher_position (department_id);
CREATE INDEX ix_item_discipline         ON curriculum_item (discipline_id);
CREATE INDEX ix_hours_lesson_type       ON curriculum_hours (lesson_type_id);
CREATE INDEX ix_assignment_group        ON teaching_assignment (group_id);
CREATE INDEX ix_assignment_item         ON teaching_assignment (curriculum_item_id);
CREATE INDEX ix_load_teacher            ON teaching_load (teacher_id);
CREATE INDEX ix_load_lesson_type        ON teaching_load (lesson_type_id);
CREATE INDEX ix_exam_item               ON exam_result (curriculum_item_id);
CREATE INDEX ix_exam_teacher            ON exam_result (teacher_id);
CREATE INDEX ix_exam_date               ON exam_result (exam_date);

-- ---------------------------------------------------------------------
-- Триггеры (межтабличные ограничения целостности)
-- ---------------------------------------------------------------------

-- Должность «доцент»/«профессор» требует такого же звания.
CREATE OR REPLACE FUNCTION fn_position_requires_title() RETURNS trigger AS $$
DECLARE
    v_title TEXT;
BEGIN
    IF NEW.category IN ('доцент', 'профессор') THEN
        SELECT academic_title INTO v_title FROM teacher WHERE id = NEW.teacher_id;
        IF v_title IS DISTINCT FROM NEW.category THEN
            RAISE EXCEPTION 'Должность "%" требует звания "%" (преподаватель id=%, звание: %)',
                NEW.category, NEW.category, NEW.teacher_id, COALESCE(v_title, 'нет');
        END IF;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_position_requires_title
    BEFORE INSERT OR UPDATE OF teacher_id, category ON teacher_position
    FOR EACH ROW EXECUTE FUNCTION fn_position_requires_title();

-- Нельзя отнять или изменить звание, пока есть должность, которая его требует.
CREATE OR REPLACE FUNCTION fn_title_change_check() RETURNS trigger AS $$
BEGIN
    IF EXISTS (SELECT 1 FROM teacher_position tp
               WHERE tp.teacher_id = NEW.id
                 AND tp.category IN ('доцент', 'профессор')
                 AND tp.category IS DISTINCT FROM NEW.academic_title) THEN
        RAISE EXCEPTION 'У преподавателя id=% есть должность доцента/профессора, звание "%" ей не соответствует',
            NEW.id, COALESCE(NEW.academic_title, 'нет');
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_title_change_check
    BEFORE UPDATE OF academic_title ON teacher
    FOR EACH ROW EXECUTE FUNCTION fn_title_change_check();

-- Докторская степень только у доцентов и профессоров: если дата защиты
--      докторской заполнена, нужна хотя бы одна должность доцента/профессора.
--      Проверка отложенная (в конце транзакции), чтобы можно было сначала
--      вставить преподавателя, а потом его должности.
CREATE OR REPLACE FUNCTION fn_doctor_requires_position() RETURNS trigger AS $$
DECLARE
    v_teacher_id INTEGER;
BEGIN
    IF TG_TABLE_NAME = 'teacher' THEN
        v_teacher_id := NEW.id;
    ELSIF TG_OP = 'DELETE' THEN
        v_teacher_id := OLD.teacher_id;
    ELSE
        v_teacher_id := NEW.teacher_id;
    END IF;

    IF EXISTS (SELECT 1 FROM teacher t
               WHERE t.id = v_teacher_id AND t.doctor_defense_date IS NOT NULL)
       AND NOT EXISTS (SELECT 1 FROM teacher_position tp
                       WHERE tp.teacher_id = v_teacher_id
                         AND tp.category IN ('доцент', 'профессор')) THEN
        RAISE EXCEPTION 'У преподавателя id=% есть докторская степень, но нет должности доцента или профессора',
            v_teacher_id;
    END IF;
    RETURN NULL;
END;
$$ LANGUAGE plpgsql;

CREATE CONSTRAINT TRIGGER trg_doctor_on_teacher
    AFTER INSERT OR UPDATE OF doctor_defense_date ON teacher
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION fn_doctor_requires_position();

CREATE CONSTRAINT TRIGGER trg_doctor_on_position
    AFTER INSERT OR UPDATE OR DELETE ON teacher_position
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION fn_doctor_requires_position();

-- Нагрузку может получить только преподаватель кафедры из поручения.
CREATE OR REPLACE FUNCTION fn_load_teacher_in_department() RETURNS trigger AS $$
DECLARE
    v_department INTEGER;
BEGIN
    SELECT department_id INTO v_department FROM teaching_assignment WHERE id = NEW.assignment_id;
    IF NOT EXISTS (SELECT 1 FROM teacher_position tp
                   WHERE tp.teacher_id = NEW.teacher_id AND tp.department_id = v_department) THEN
        RAISE EXCEPTION 'Преподаватель id=% не работает на кафедре id=% из учебного поручения id=%',
            NEW.teacher_id, v_department, NEW.assignment_id;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_load_teacher_in_department
    BEFORE INSERT OR UPDATE OF assignment_id, teacher_id ON teaching_load
    FOR EACH ROW EXECUTE FUNCTION fn_load_teacher_in_department();

-- Строка плана в поручении должна относиться к плану группы.
CREATE OR REPLACE FUNCTION fn_assignment_item_in_group_plan() RETURNS trigger AS $$
BEGIN
    IF NOT EXISTS (SELECT 1
                   FROM study_group g
                   JOIN curriculum_item ci ON ci.curriculum_id = g.curriculum_id
                   WHERE g.id = NEW.group_id AND ci.id = NEW.curriculum_item_id) THEN
        RAISE EXCEPTION 'Строка плана id=% не относится к плану группы id=%',
            NEW.curriculum_item_id, NEW.group_id;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_assignment_item_in_group_plan
    BEFORE INSERT OR UPDATE OF group_id, curriculum_item_id ON teaching_assignment
    FOR EACH ROW EXECUTE FUNCTION fn_assignment_item_in_group_plan();

-- Строка плана в результате экзамена должна относиться к плану группы студента.
CREATE OR REPLACE FUNCTION fn_exam_item_in_student_plan() RETURNS trigger AS $$
BEGIN
    IF NOT EXISTS (SELECT 1
                   FROM student s
                   JOIN study_group g ON g.id = s.group_id
                   JOIN curriculum_item ci ON ci.curriculum_id = g.curriculum_id
                   WHERE s.id = NEW.student_id AND ci.id = NEW.curriculum_item_id) THEN
        RAISE EXCEPTION 'Строка плана id=% не относится к плану группы студента id=%',
            NEW.curriculum_item_id, NEW.student_id;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_exam_item_in_student_plan
    BEFORE INSERT OR UPDATE OF student_id, curriculum_item_id ON exam_result
    FOR EACH ROW EXECUTE FUNCTION fn_exam_item_in_student_plan();

-- Руководитель диплома должен работать на кафедре факультета, где учатся
--      студенты этой работы.
CREATE OR REPLACE FUNCTION fn_diploma_supervisor_faculty() RETURNS trigger AS $$
DECLARE
    v_bad_student INTEGER;
BEGIN
    IF TG_TABLE_NAME = 'student' THEN
        IF NEW.diploma_id IS NULL THEN
            RETURN NEW;
        END IF;
        IF NOT EXISTS (SELECT 1
                       FROM diploma d
                       JOIN teacher_position tp ON tp.teacher_id = d.supervisor_id
                       JOIN department dep ON dep.id = tp.department_id
                       JOIN study_group g ON g.faculty_id = dep.faculty_id
                       WHERE d.id = NEW.diploma_id AND g.id = NEW.group_id) THEN
            RAISE EXCEPTION 'Руководитель диплома id=% не работает на кафедре факультета студента id=%',
                NEW.diploma_id, NEW.id;
        END IF;
        RETURN NEW;
    END IF;

    -- таблица diploma: смена руководителя, проверяем всех студентов работы
    SELECT s.id INTO v_bad_student
    FROM student s
    JOIN study_group g ON g.id = s.group_id
    WHERE s.diploma_id = NEW.id
      AND NOT EXISTS (SELECT 1
                      FROM teacher_position tp
                      JOIN department dep ON dep.id = tp.department_id
                      WHERE tp.teacher_id = NEW.supervisor_id
                        AND dep.faculty_id = g.faculty_id)
    LIMIT 1;
    IF v_bad_student IS NOT NULL THEN
        RAISE EXCEPTION 'Новый руководитель (id=%) не работает на факультете студента id=%',
            NEW.supervisor_id, v_bad_student;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_student_diploma_faculty
    BEFORE INSERT OR UPDATE OF diploma_id, group_id ON student
    FOR EACH ROW EXECUTE FUNCTION fn_diploma_supervisor_faculty();

CREATE TRIGGER trg_diploma_supervisor_faculty
    BEFORE UPDATE OF supervisor_id ON diploma
    FOR EACH ROW EXECUTE FUNCTION fn_diploma_supervisor_faculty();
DROP TABLE IF EXISTS exam_result          CASCADE;
DROP TABLE IF EXISTS teaching_load        CASCADE;
DROP TABLE IF EXISTS teaching_assignment  CASCADE;
DROP TABLE IF EXISTS curriculum_hours     CASCADE;
DROP TABLE IF EXISTS curriculum_item      CASCADE;
DROP TABLE IF EXISTS lesson_type          CASCADE;
DROP TABLE IF EXISTS discipline           CASCADE;
DROP TABLE IF EXISTS student              CASCADE;
DROP TABLE IF EXISTS diploma              CASCADE;
DROP TABLE IF EXISTS teacher_position     CASCADE;
DROP TABLE IF EXISTS teacher              CASCADE;
DROP TABLE IF EXISTS study_group          CASCADE;
DROP TABLE IF EXISTS curriculum           CASCADE;
DROP TABLE IF EXISTS department           CASCADE;
DROP TABLE IF EXISTS faculty              CASCADE;

-- Функции триггеров
DROP FUNCTION IF EXISTS fn_position_requires_title();
DROP FUNCTION IF EXISTS fn_title_change_check();
DROP FUNCTION IF EXISTS fn_doctor_requires_position();
DROP FUNCTION IF EXISTS fn_load_teacher_in_department();
DROP FUNCTION IF EXISTS fn_assignment_item_in_group_plan();
DROP FUNCTION IF EXISTS fn_exam_item_in_student_plan();
DROP FUNCTION IF EXISTS fn_diploma_supervisor_faculty();

-- Последовательности (обычно уже удалены вместе с таблицами, так как привязаны к их столбцам)
DROP SEQUENCE IF EXISTS exam_result_seq;
DROP SEQUENCE IF EXISTS teaching_load_seq;
DROP SEQUENCE IF EXISTS teaching_assignment_seq;
DROP SEQUENCE IF EXISTS curriculum_hours_seq;
DROP SEQUENCE IF EXISTS curriculum_item_seq;
DROP SEQUENCE IF EXISTS lesson_type_seq;
DROP SEQUENCE IF EXISTS discipline_seq;
DROP SEQUENCE IF EXISTS teacher_position_seq;
DROP SEQUENCE IF EXISTS student_seq;
DROP SEQUENCE IF EXISTS diploma_seq;
DROP SEQUENCE IF EXISTS teacher_seq;
DROP SEQUENCE IF EXISTS study_group_seq;
DROP SEQUENCE IF EXISTS curriculum_seq;
DROP SEQUENCE IF EXISTS department_seq;
DROP SEQUENCE IF EXISTS faculty_seq;
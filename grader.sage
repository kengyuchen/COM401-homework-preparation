####################
# Author: Keng-Yu Chen
# Email: keng-yu.chen@epfl.ch
# Last modified: 2026-10-09
####################

from argparse import ArgumentParser, RawDescriptionHelpFormatter
import csv
import os
from tqdm import tqdm
import math
import re
from sage.misc.python import Python

description_text = (
    "This grader outputs grades for student exercises in SageMath.\n\n"
    "The output contains the following files:\n"
    "1. grade.csv: a csv file of all the students' grades.\n"
    "2. (for each student) <student_folder>/<ID>-comments.txt: comments for the student in a specific folder name to upload\n\n"
    "The compiler should be run with the command:\n"
    "    sage grader.sage <student_grading_worksheet> <student_list.csv> <answer_dir> <params_dir> <output_dir> <grade_func_1> <grade_func_2> ...\n"
    "<student_grading_worksheet>: csv file exported from Moodle.\n"
    "<student_list.csv>: csv file with three columns: First name, Last name, ID numbers.\n"
    "    The first row is the header and will not be used in the compiler.\n"
    "<answer_dir>: directory of students' answers. Each student's answers should be in a subdirectory whose name includes their IDs.\n"
    "<params_dir>: root directory of students' parameters under params/<ID> and correct answers under answers/<ID>.\n"
    "<output_dir>: directory to save the output files. Each student's <ID>-comments.txt will be saved in a subdirectory.\n"
    "<grade_func_n>: grading function files (WITH .py or .sage extension). See README.md and grading_basic.sage for its format.\n"
)


def find_dir_with_pattern(root_dir, pattern, return_full = True):
    '''
    Find the first subdirectory of root_dir whose name contains pattern.

    Arguments:
        root_dir: path of the directory to search (not searched recursively).
        pattern: substring to look for in the subdirectory names, e.g. a Moodle
            participant number. If None, nothing is searched.
        return_full: if True, return the full path (root_dir/name);
            if False, return only the subdirectory name.

    Returns:
        The full path or name (str) of the first matching subdirectory,
        or None if pattern is None or no subdirectory matches.

    Warning:
        This is a plain substring match, so "12" also matches a folder
        containing "123". It is safe only if all participant numbers have
        the same number of digits.
    '''
    if pattern is None:
        return None
    for name in os.listdir(root_dir):
        full_path = os.path.join(root_dir, name)
        if os.path.isdir(full_path) and pattern in name:
            if return_full:
                return full_path
            else:
                return name
    return None

def sage_import(module_name, func_name='*'):
    '''
    Import a function from a .sage (or .py) file into the global namespace,
    like `from <module> import <func_name>`.

    Arguments:
        module_name: file name of the module, with or without extension,
            e.g. "grading_basic.sage". A .sage file is first preparsed into
            <module>.py (overwriting any existing <module>.py).
        func_name: name of the function to import; '*' imports everything.

    Returns:
        None. The imported name(s) become available as globals of this script,
        e.g. after sage_import("grading_basic.sage", "grade"), call grade(...).

    Files written:
        <module>.py: the preparsed Python version of <module>.sage.

    Warning:
        The file must be in the current working directory: a path such as
        "dir/grading_basic.sage" does not work.
    '''
    module_name = os.path.splitext(module_name)[0]
    os.system('sage --preparse ' + module_name + '.sage')
    os.system('mv ' + module_name + '.sage.py ' + module_name + '.py')

    python = Python()
    python.eval('from ' + module_name + ' import ' + func_name, globals())

def round_to_quarter_up(x):
    '''
    Round x to the nearest multiple of 0.25, rounding ties upwards.

    Arguments:
        x: number to round (int or float).

    Returns:
        A float that is a multiple of 0.25 with at most 2 decimals,
        e.g. 4.1 -> 4.0, 4.125 -> 4.25, 4.2 -> 4.25.
    '''
    y = x * 4
    frac = y - math.floor(y)

    # Treat values within 1e-9 of .5 as ties, to absorb float errors.
    if abs(frac - 0.5) < 1e-9:
        # Round ties upwards.
        rounded = float((math.floor(y) + 1) / 4)
    else:
        rounded = float(round(y) / 4)
    # Keep at most 2 decimals.
    s = f"{rounded:.2f}"
    return float(s)

def main():
    '''
    Grade all students and write their grades and comment files.

    Usage (command line):
        sage grader.sage <student_grading_worksheet> <student_list.csv> <answer_dir> <params_dir> <output_dir> <grade_func_1> <grade_func_2> ...

    Arguments:
        student_grading_worksheet: csv exported from Moodle. Column 1 contains
            the participant identifier (e.g. "Participant 123456"), column 3
            the student ID. The first row is a header and is skipped.
        student_list: csv with columns First name, Last name, ID.
            The first row is a header and is skipped.
        answer_dir: directory of submissions downloaded from Moodle; each
            student's <ID>-answers.sage is in a subdirectory whose name
            contains their participant number.
        params_dir: output directory of compiler.py, containing
            answers/<ID>-answers.sage and params/<ID>/<ID>-params.sage.
        output_dir: directory where the results are written.
        grade_funcs: grading files (.sage or .py) in the current working
            directory, one per exercise, each defining
            grade(student_ans, correct_ans, student_params) -> (score, total, comment).

    Returns:
        None.

    Files written:
        <output_dir>/grade.csv: First name, Last name, ID number, Grade, Remarks
            for every student in student_list (in that order); students
            without a submission have empty Grade and Remarks.
        <output_dir>/<Moodle folder name>/<ID>-comments.txt: score and comments
            for each student who submitted.

    Grade = 1 + 5 * (average of score/total over all exercises), rounded to a
    multiple of 0.25 (ties upwards). If any grading function raises an error,
    the grade is 1.0 and the error type is put in Remarks.
    '''
    parser = ArgumentParser(
        description=description_text,
        formatter_class=RawDescriptionHelpFormatter
    )
    parser.add_argument(
        "student_grading_worksheet",
        type = str,
        help = "student grading worksheet in csv exported from Moodle.",
        default = "Grades-COM-401-Parameters HW1.csv",
    )
    parser.add_argument(
        "student_list",
        type = str,
        help = "student list in csv.",
        default = "student_list.csv",
    )
    parser.add_argument(
        "answer_dir",
        type = str,
        help = "directory of students' answers.",
        default = "Answers",
    )
    parser.add_argument(
        "params_dir",
        type = str,
        help = "directory of students' parameters and correct answers.",
        default = "params_dir",
    )
    parser.add_argument(
        "output_dir",
        type = str,
        help = "output directory.",
        default = "output",
    )
    parser.add_argument("grade_funcs", nargs="*", help="Exercises")
    args = parser.parse_args()
    

    student_list = []
    grade_list = []
    with open(args.student_list, newline='') as csvfile:
        reader = csv.reader(csvfile)
        next(reader)
        for row in reader:
            student_list.append((row[0], row[1], row[2]))
    grading_worksheet = []
    with open(args.student_grading_worksheet, newline='') as csvfile:
        reader = csv.reader(csvfile)
        next(reader)
        for row in reader:
            grading_worksheet.append((row[0], row[1], row[2]))
    
    os.makedirs(args.output_dir, exist_ok=True)
    for student in tqdm(student_list):
        # Find the corresponding participant number.
        participant_number = None
        for worksheet_row in grading_worksheet:
            if student[2] == worksheet_row[2]:
                digit_match = re.search(r"\d", worksheet_row[0])
                if digit_match:
                    participant_number = worksheet_row[0][digit_match.start():]
        student_ans_dir = find_dir_with_pattern(args.answer_dir, participant_number)
        if student_ans_dir is None:
            continue
        student_ans = os.path.join(student_ans_dir, f"{student[2]}-answers.sage")
        correct_ans = os.path.join(args.params_dir, "answers", f"{student[2]}-answers.sage")
        student_params = os.path.join(args.params_dir, "params", f"{student[2]}", f"{student[2]}-params.sage")
        
        scores = []
        comments = ""
        remarks = ""
        grading_error = False
        for i in range(len(args.grade_funcs)):
            sage_import(args.grade_funcs[i], "grade")
            try:
                ex_score, ex_total, ex_comment = grade(student_ans, correct_ans, student_params)
                scores.append(ex_score / ex_total)
                comments += f"# ---- Exercise {i+1} ----\n"
                comments += f"Score: {ex_score} / {ex_total}\n"
                comments += ex_comment + "\n\n"
            except FileNotFoundError:
                grading_error = True
                comments += f"# FileNotFoundError\n"
                remarks = "FileNotFoundError"
                print(f"FileNotFoundError for student ID {student[2]} Participant number {participant_number}")
                break
            except:
                grading_error = True
                comments += f"# Grading Error\n"
                remarks = "Grading Error"
                print(f"Grading Error for student ID {student[2]} Participant number {participant_number}")
                break
        
        if not grading_error:
            score = sum(scores) / len(scores)
            rounded_score = round_to_quarter_up(score * 5) + 1
        else:
            rounded = 1.00
            rounded_score = float(f"{rounded:.2f}")
        # Use the same folder name as the Moodle submission, so the comments can be uploaded back.
        student_ans_dir_short = find_dir_with_pattern(args.answer_dir, participant_number, return_full=False)
        student_comment_dir = os.path.join(args.output_dir, student_ans_dir_short)
        os.makedirs(student_comment_dir, exist_ok=True)
        with open(os.path.join(student_comment_dir, f"{student[2]}-comments.txt"), "w") as f:
            f.write(f"# id = {student[2]}\n")
            f.write(f"# Score: {rounded_score}\n\n")
            f.write(comments)

        grade_list.append((student[0], student[1], student[2], rounded_score, remarks))

    data = []
    data.append(["First name", "Last name", "ID number", "Grade", "Remarks"])
    for student in student_list:
        # Find the corresponding grade.
        submitted = False
        for grade_row in grade_list:
            if student[2] == grade_row[2]:
                data.append(grade_row)
                submitted = True
                break
        if not submitted:
            data.append((student[0], student[1], student[2]))
    output_csv = os.path.join(args.output_dir, "grade.csv")
    with open(output_csv, "w", newline="") as f:
        writer = csv.writer(f)
        writer.writerows(data)

if __name__ == "__main__":
    main()

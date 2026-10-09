####################
# Author: Keng-Yu Chen
# Email: keng-yu.chen@epfl.ch
# Last modified: 2026-10-09
####################

import os
import csv
from argparse import ArgumentParser
import re
import shutil

def pack_params(student_filenames_csv, student_params_folder, output_dir):
    '''
    Copy each student's parameter and blank answer files into a folder named
    as Moodle expects, ready to be zipped and uploaded as feedback files.

    Arguments:
        student_filenames_csv: either
            - a path (str) to a csv file with columns filename, id, or
            - a list of rows [filename, id], such as the output of create_filenames.
            In both cases the first row is a header and is skipped.
        student_params_folder: the params/ directory produced by compiler.py,
            containing <ID>/<ID>-params.sage and <ID>/<ID>-answers.sage.
        output_dir: directory where the Moodle folders are created.

    Returns:
        None.

    Files written (for each student):
        <output_dir>/<filename>/<ID>-params.sage: copy of the student's parameters.
        <output_dir>/<filename>/<ID>-answers.sage: copy of the student's blank answers.
    '''
    student_filenames = []
    if type(student_filenames_csv) is str:
        with open(student_filenames_csv, newline='') as csvfile:
            reader = csv.reader(csvfile)
            next(reader)
            for row in reader:
                student_filenames.append((row[0], row[1]))
    else:
        for row in student_filenames_csv[1:]:
            student_filenames.append((row[0], row[1]))
   
    for student in student_filenames:
        student_filename = student[0]
        student_id = student[1]
        params_path = os.path.join(student_params_folder, f"{student_id}/{student_id}-params.sage")
        answers_path = os.path.join(student_params_folder, f"{student_id}/{student_id}-answers.sage")
        dst_dir = os.path.join(output_dir, student_filename)
        # Create the folder if it does not exist.
        os.makedirs(dst_dir, exist_ok=True)

        # Copy both files into the folder, keeping their names.
        dst = os.path.join(dst_dir, os.path.basename(params_path))
        shutil.copy(params_path, dst)
        dst = os.path.join(dst_dir, os.path.basename(answers_path))
        shutil.copy(answers_path, dst)


def create_filenames(student_grading_worksheet, output_csv = None):
    '''
    Build the Moodle folder name of each student from a grading worksheet.

    Arguments:
        student_grading_worksheet: path to the csv exported from Moodle.
            Column 1 contains the participant identifier (e.g. "Participant 123456"),
            column 2 the full name, column 3 the student ID.
            The first row is a header and is skipped.
        output_csv: optional path; if given, the result is also written there as csv.

    Returns:
        A list of rows; the first row is the header ["filename", "id"], followed by
        ["<Full name>_<participant number>_assignsubmission_file_", "<ID>"]
        for each student. This can be passed directly to pack_params.

    Files written:
        <output_csv>: the returned rows as a csv file (only if output_csv is given).

    If a participant identifier contains no digit, an error message is printed
    and the program stops with exit code 1.
    '''
    grading_worksheet = []
    with open(student_grading_worksheet, newline='') as csvfile:
        reader = csv.reader(csvfile)
        next(reader)
        for row in reader:
            grading_worksheet.append((row[0], row[1], row[2]))
    
    data = []
    data.append(["filename", "id"])
    for worksheet_row in grading_worksheet:
        digit_match = re.search(r"\d", worksheet_row[0])
        if digit_match:
            participate_number = worksheet_row[0][digit_match.start():]
            filename = f"{worksheet_row[1]}_{participate_number}_assignsubmission_file_"
            data.append([filename, worksheet_row[2]])
        else:
            print(f"Error: no participant number found in \"{worksheet_row[0]}\" "
                  f"(name: {worksheet_row[1]}, ID: {worksheet_row[2]}) in {student_grading_worksheet}")
            exit(1)

    if output_csv is not None:
        with open(output_csv, "w", newline="") as f:
            writer = csv.writer(f)
            writer.writerows(data)

    return data

def main():
    parser = ArgumentParser()
    parser.add_argument(
        "student_grading_worksheet",
        type = str,
        help = "student grading worksheet in csv exported from Moodle.",
        default = "Grades-COM-401-Parameters HW1.csv",
    )
    parser.add_argument(
        "student_params_folder",
        type = str,
        help = "folder containing student parameter files.",
        default = "out/params",
    )
    parser.add_argument(
        "output_dir",
        type = str,
        help = "output directory for processed files.",
        default = "upload",
    )
    args = parser.parse_args()

    data = create_filenames(args.student_grading_worksheet, None)
    pack_params(data, args.student_params_folder, args.output_dir)


if __name__ == "__main__":
    main()

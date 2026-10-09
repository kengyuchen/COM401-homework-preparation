####################
# Author: Keng-Yu Chen
# Email: keng-yu.chen@epfl.ch
# Last modified: 2026-10-09
####################

from argparse import ArgumentParser, RawDescriptionHelpFormatter
import csv
import hashlib
import subprocess
import os
from tqdm import tqdm

description_text = (
    "This compiler generates parameters for student exercises in SageMath.\n\n"
    "The output contains three files for each student:\n"
    "1. params/id-params.sage: parameters\n"
    "2. params/id-answers.sage: blank answers for students to fill in\n"
    "3. answers/id-answers.sage: template answers for grading\n\n"
    "The compiler should be run with the command:\n"
    "    python3 compiler.py <student_list.csv> <output_dir> <salt> <exercise_1> <exercise_2> ...\n"
    "<student_list.csv>: csv file with three columns: First Name, Last Name, IDs.\n"
    "    The first row is the header and will not be used in the compiler.\n"
    "<output_dir>: directory to save the output files. Each student's files will be saved in a subdirectory named after their ID.\n"
    "<salt>: a string used to seed the random generator for reproducibility.\n"
    "<exercise_n>: exercise files (WITH .py or .sage extension). They should output parameters in stdout and answers in stderr.\n"
)

def main():
    '''
    Generate per-student parameters, blank answers and template answers.

    Usage (command line):
        python3 compiler.py <student_list.csv> <output_dir> <salt> <exercise_1> <exercise_2> ...

    Arguments:
        student_list: path to a csv file with columns First Name, Last Name, ID.
            The first row is a header and is skipped.
        output_dir: directory where the output files are written.
        salt: string combined with each student ID to derive the student's seed:
            seed = int(SHA512(salt + "_" + ID)) mod 2^32.
        exercises: paths to exercise files (.py or .sage). Each one is run as
            `sage <exercise> <seed>` and must print parameters to stdout and
            answers to stderr, one `Q{x}{y}_{z}=value` per line.

    Returns:
        None.

    Files written (for each student ID):
        <output_dir>/params/<ID>/<ID>-params.sage: parameters of all exercises.
        <output_dir>/params/<ID>/<ID>-answers.sage: blank answers, where every
            `Q...=value` line becomes `Q...=None`.
        <output_dir>/answers/<ID>-answers.sage: template (correct) answers,
            including the seed used for this student.

    If an exercise exits with a non-zero code, the error is printed and the
    program stops with exit code 1.
    '''
    parser = ArgumentParser(
        description=description_text,
        formatter_class=RawDescriptionHelpFormatter
    )
    parser.add_argument(
        "student_list",
        type = str,
        help = "student list in csv.",
        default = "student_list.csv",
    )
    parser.add_argument(
        "output_dir",
        type = str,
        help = "output directory.",
        default = "output/",
    )
    parser.add_argument(
        "salt",
        type = str,
        help = "salt for random generator.",
    )
    parser.add_argument("exercises", nargs="*", help="Exercises")
    args = parser.parse_args()


    student_list = []
    with open(args.student_list, newline='') as csvfile:
        reader = csv.reader(csvfile)
        next(reader)
        for row in reader:
            student_list.append((row[0], row[1], row[2]))

    ans_dir = os.path.join(args.output_dir, "answers")
    params_dir = os.path.join(args.output_dir, "params")
    os.makedirs(ans_dir, exist_ok=True)
    os.makedirs(params_dir, exist_ok=True)
    for student in tqdm(student_list):
        student_dir = os.path.join(params_dir, student[2])
        os.makedirs(student_dir, exist_ok=True)
        seed_str = args.salt + "_" + student[2]
        seed_value = int(hashlib.sha512(seed_str.encode()).hexdigest(), 16) % (2**32)

        params_text = ""
        ans_text = ""
        for ext_n in range(len(args.exercises)):
            # Run the exercise; capture stdout (parameters) and stderr (answers) as text.
            result = subprocess.run(
                ["sage", args.exercises[ext_n], str(seed_value)],
                capture_output=True,
                text=True
            )
            params_text += f"# ---- Exercise {ext_n+1} ----\n"
            params_text += result.stdout + "\n"

            ans_text += f"# ---- Exercise {ext_n+1} ----\n"
            ans_text += result.stderr + "\n"

            if result.returncode != 0:
                print(f"Error in exercise {args.exercises[ext_n]} for student {student[2]}: {result.stderr}")
                exit(1)

        # Build the blank answers: replace the value of every answer line with None.
        new_lines = []
        for line in ans_text.splitlines():
            if line.startswith("Q") and "=" in line:
                index = line.index("=")
                line = line[:index+1] + "None"
            new_lines.append(line)
        blank_ans_text = "\n".join(new_lines)

        with open(os.path.join(student_dir, f"{student[2]}-params.sage"), "w") as f:
            f.write(f"# id = {student[2]}\n\n")
            f.write(params_text)

        with open(os.path.join(ans_dir, f"{student[2]}-answers.sage"), "w") as f:
            f.write(f"# id = {student[2]}\n")
            f.write(f"seed = {seed_value}\n")
            f.write(ans_text)

        with open(os.path.join(student_dir, f"{student[2]}-answers.sage"), "w") as f:
            f.write(f"# id = {student[2]}\n\n")
            f.write(blank_ans_text)

if __name__ == "__main__":
    main()


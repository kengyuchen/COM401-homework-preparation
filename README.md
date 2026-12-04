This package contains files for creating and grading homework for course COM-401.

# Parameter Generation

Basic usage:

```bash
python3 compiler.py <student_list.csv> <output_dir> <salt> <exercise_1> <exercise_2> ...
```

* `<student_list.csv>`: csv file with three columns: First Name, Last Name, IDs.

    * The first row is the header and will not be used in the compiler.

* `<output_dir>`: directory to save the output files. Each student's files will be saved in a subdirectory named after their ID. 

* `<salt>`: a string used to seed the random generator (SHA512) for reproducibility.

* `<exercise_n>`: exercise files (WITH .py or .sage extension). They should output **parameters** in **stdout** and **answers** in **stderr**.

    * Each `exercise` will be run by the command:

        ```bash
        sage exercise.sage <seed>
        ```

        * `<seed>`: random seed, which can be used by `set_random_seed(<seed>)`.

    * All **parameters**/**answers** should be in the format `Q{x}{y}_{z}=n`, one parameter/answer in each line.

        * `{x}`: Exercise index; e.g., 1, 2, etc.
        * `{y}` Question in the exercise; e.g., a, b, etc.
        * `{z}`: Variable names; e.g., `msg`
        * `n`: Variable values; e.g., `"Hello World"`

    * See `hwtemp.sage` as an example.

The output file structure is as follows.

```bash
<output_dir>/
├── params/
│   ├── id1/
│   │   ├── id1-params.sage
│   │   └── id1-answers.sage
│   ├── id2/
│   │   ├── id2-params.sage
│   │   └── id2-answers.sage
│   ...
└── answers/
    ├── id1-answers.sage
    └── id2-answers.sage
    ...
```

* `params/`: All students' parameters and blank answers.
    * Blank answers are template answers (in `answers/` ) with variable values **replaced with** `None`.
* `answers/`: Template (correct) answers for all students.

## Uploading Parameters

Parameters (`id-params.sage`) and blank answers `id-answers.sage` are provided via the **Feedback** function of Assignment on Moodle.

### On Moodle:

* Add an Assignment called *Parameters* with **Feedback**.

    * This is only for providing parameters. Students should submit their answers in another assignment.

* Download the grading worksheet for this assignment via **Download grading worksheet**.

    ![image-grading_worksheet](Images/image-grading.png)

    * The grading worksheet is a csv file, containing an identifier (different from student ID number) for each student.
    * Moodle uses different grading worksheet for different assignments, so we cannot reuse previous grading worksheets.

### Preparing Files to Upload

Basic usage:

```bash
python3 prepare_params.py <student_grading_worksheet> <student_params_folder> <output_dir>
```

* `<student_grading_worksheet>`: student grading worksheet in csv exported from Moodle.

* `<student_params_folder>`: folder containing student parameter and empty answer files.

* `<output_dir>` : output directory for processed files.

    * The output file structure is as follows.

    ```bash
    <output_dir>/
    ├── <Student Name 1_ID1_assignsubmission_file_>
    │   ├── id1-params.sage
    │   └── id1-answers.sage
    ├── <Student Name 2_ID2_assignsubmission_file_>
    │   ├── id2-params.sage
    │   └── id2-answers.sage
    ...
    ```

After generating `<output_dir>`, compress it into a zip file and upload to Moodle via **upload multiple feedback files in a zip**.

![image-feedback](Images/image-grading.png)



# Grading

For each exercise, one needs also to implement a `grade` function.

```python
def grade(student_ans, correct_ans, student_params = None)  -> tuple[float, float, str]:
```

* `student_ans`: file path of the student's answers id-answers.sage.
* `correct_ans`: file path of the template answers id-answers.sage, generated while parameter generation.
* `student_params`: file path of student's parameters id-params.sage. This may be omitted if the parameters are not used in grading.

The function `grade` should return three values:

* score: score of the student.

* total: total score a student can have at most.

* comment: comment for the student.

Two templates are provided:

* `grading_basic.sage`: compares each `Q1` variable in `student_ans` and `correct_ans`. Variables that are not equal are given in `comment`.
* `grading_verify.sage`: does not compare with `correct_ans`, but runs a verification function on the student's answers (here, checking that the student's signatures `Q2a`/`Q2b` are valid for the public keys and messages in `student_params`). Use this when several answers can be correct.



Run grading for all students:

```bash
sage grader.sage <student_grading_worksheet> <student_list.csv> <answer_dir> <params_dir> <output_dir> <grade_func_1> <grade_func_2> ...
```

* `<student_grading_worksheet>`: csv file exported from Moodle.
* `<student_list.csv>`: csv file with three columns: First name, Last name, ID numbers.
    * The first row is the header and will not be used in the compiler.
* `<answer_dir>`: directory of students' answers downloaded from Moodle. Each student's answers should be in a subdirectory whose name includes their participant number (as in the grading worksheet).
* `<params_dir>`: root directory of students' parameters under params/<ID> and correct answers under answers/<ID>.
* `<output_dir>`: directory to save the output files. Each student's `<ID>-comments.txt` will be saved in a subdirectory.
* `<grade_func_n>`: grading function files (WITH .py or .sage extension).




* `<student_grading_worksheet>`: grading worksheet (csv) exported from Moodle for the assignment where students submit their answers. It links each student ID to a participant number.

* `<student_list.csv>`: csv file with three columns: First name, Last name, ID numbers.
    * The first row is the header and will not be used in the grader.
    
* `<answer_dir>`: directory of students' answers downloaded from Moodle, in either format:
    * one subdirectory per student, whose name contains `_<participant number>_` and which contains `<ID>-answers.sage`; or
    * all files directly in `<answer_dir>`, each named `<Full Name>_<participant number>_assignsubmission_file_<file name>`.
      
    
    In both formats, only the file `<ID>-answers.sage` is graded. A student who submitted files under other names only gets a `FileNotFoundError` for every exercise, i.e. grade `1.0`.
    
* `<params_dir>`: the `<output_dir>` of `compiler.py`, with students' parameters under `params/<ID>/` and correct answers in `answers/<ID>-answers.sage`.

* `<output_dir>`: directory to save the output files (see below).

* `<grade_func_n>`: grading function files (WITH .py or .sage extension), one per exercise, in the order of the exercises.

> [!WARNING]
> * **Grading function files must be in the current working directory** (the directory where you run `sage grader.sage`). Passing a path such as `dir/grading_basic.sage` does not work.
> * **Grading function file names must be valid Python module names** (e.g. `hw1_grading_ex1.sage`, no hyphens) and distinct. Each `.sage` file is preparsed once into `<name>.py`, overwriting any existing file of that name.



The output file structure is as follows.

```bash
<output_dir>/
├── grade.csv
├── <Student Name 1_ID1_assignsubmission_file_>
│   └── id1-comments.txt
├── <Student Name 2_ID2_assignsubmission_file_>
│   └── id2-comments.txt
...
```

* `grade.csv`: All students' grades in a csv containing five columns: First name, Last name, ID number, Grade, Remarks.
    * The order is arranged according to <student_list.csv>.
    * Grade is rounded to be a multiple of `0.25` from `1.0` to `6.0`.

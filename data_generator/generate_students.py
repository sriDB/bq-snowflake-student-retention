"""Generate a synthetic student dataset for the retention pipeline.

Every row is made up. No real student, school or record is used, so the
data can be shared freely. The script uses only the Python standard
library and a fixed seed, so the same arguments always give the same files.

Usage:
    python data_generator/generate_students.py --students 5000 --out data/
"""
from __future__ import annotations

import argparse
import csv
import datetime as dt
import random
from pathlib import Path

PROGRAMS = [
    # program_id, program_name, school, degree_level
    ("P100", "BS Information Technology", "Technology", "Bachelor"),
    ("P110", "BS Cybersecurity", "Technology", "Bachelor"),
    ("P120", "BS Data Analytics", "Technology", "Bachelor"),
    ("P200", "BS Business Administration", "Business", "Bachelor"),
    ("P210", "BS Accounting", "Business", "Bachelor"),
    ("P300", "BS Nursing (RN to BSN)", "Nursing", "Bachelor"),
    ("P310", "BS Health Sciences", "Health Sciences", "Bachelor"),
    ("P400", "BS Psychology", "Social Sciences", "Bachelor"),
    ("P500", "AAS Medical Assisting", "Health Sciences", "Associate"),
    ("P600", "MS Data Analytics", "Technology", "Master"),
    ("P610", "MBA", "Business", "Master"),
    ("P700", "Cert. Paralegal Studies", "Social Sciences", "Certificate"),
]

COURSES_PER_PROGRAM = 6
TERM_WEEKS = 10
TERM_STARTS = [  # ten-week online terms, made up
    dt.date(2024, 1, 8), dt.date(2024, 3, 25), dt.date(2024, 6, 10),
    dt.date(2024, 8, 26), dt.date(2024, 11, 11), dt.date(2025, 1, 6),
    dt.date(2025, 3, 24), dt.date(2025, 6, 9),
]

AGE_BANDS = ["18-24", "25-34", "35-44", "45+"]
GENDERS = ["Female", "Male", "Another identity", "Not reported"]
RACE_ETHNICITY = [
    "White", "Black or African American", "Hispanic or Latino", "Asian",
    "Two or more races", "American Indian or Alaska Native",
    "Native Hawaiian or Pacific Islander", "Not reported",
]
RACE_WEIGHTS = [52, 18, 15, 5, 5, 1.5, 0.5, 3]
STATES = ["IN", "TX", "FL", "CA", "OH", "GA", "NC", "VA", "AZ", "IL", "WA", "WY"]

NOTE_TEMPLATES = {
    "financial": [
        "Student asked about payment plan options before next term.",
        "Concerned about losing aid eligibility; referred to financial aid.",
        "Mentioned tuition balance is stopping registration.",
    ],
    "academic": [
        "Struggling with statistics course, set up tutoring sessions.",
        "Missed two assignments, discussed a study schedule.",
        "Wants to change program, reviewed credit transfer.",
    ],
    "personal": [
        "Work hours increased, may drop to part time.",
        "Family caregiving is taking time away from coursework.",
        "Deployment coming up, asked about a leave of absence.",
    ],
    "positive": [
        "On track and planning to take two courses next term.",
        "Asked about honors society and graduation timeline.",
        "Doing well, no concerns raised.",
    ],
}


def term_rows():
    rows = []
    for i, start in enumerate(TERM_STARTS, start=1):
        end = start + dt.timedelta(weeks=TERM_WEEKS) - dt.timedelta(days=1)
        rows.append({
            "term_id": f"T{i:02d}",
            "term_seq": i,
            "term_name": f"{start:%Y} Term {((i - 1) % 5) + 1}",
            "start_date": start.isoformat(),
            "end_date": end.isoformat(),
        })
    return rows


def course_rows():
    rows = []
    for pid, pname, _school, level in PROGRAMS:
        for n in range(1, COURSES_PER_PROGRAM + 1):
            rows.append({
                "course_id": f"{pid}-C{n}",
                "program_id": pid,
                "course_name": f"{pname} {n:02d}",
                "credits": 5 if level != "Certificate" else 3,
            })
    return rows


def generate(n_students: int, out: Path, seed: int) -> None:
    rng = random.Random(seed)
    out.mkdir(parents=True, exist_ok=True)
    terms = term_rows()
    courses = course_rows()
    courses_by_program = {}
    for c in courses:
        courses_by_program.setdefault(c["program_id"], []).append(c)

    students, enrollments, activity, notes, program_changes = [], [], [], [], []
    note_id = 0

    for s in range(1, n_students + 1):
        sid = f"S{s:06d}"
        # Weighted toward a few large programs so small cells appear naturally.
        prog = rng.choices(PROGRAMS, weights=[14, 9, 7, 15, 6, 12, 6, 9, 5, 4, 5, 2])[0]
        cohort_idx = rng.randrange(0, len(terms) - 2)
        first_gen = rng.random() < 0.45
        pell = rng.random() < 0.5
        military = rng.random() < 0.18
        age_band = rng.choices(AGE_BANDS, weights=[15, 38, 28, 19])[0]
        part_time = rng.random() < 0.55
        students.append({
            "student_id": sid,
            "cohort_term_id": terms[cohort_idx]["term_id"],
            "age_band": age_band,
            "gender": rng.choices(GENDERS, weights=[60, 36, 1, 3])[0],
            "race_ethnicity": rng.choices(RACE_ETHNICITY, weights=RACE_WEIGHTS)[0],
            "state": rng.choice(STATES),
            "first_generation": first_gen,
            "pell_eligible": pell,
            "military_affiliated": military,
            "enrollment_intensity": "Part time" if part_time else "Full time",
        })

        # Base chance to persist each term; lowered by risk factors.
        persist = 0.86 - 0.05 * first_gen - 0.04 * part_time + 0.03 * military
        program_id = prog[0]
        program_changes.append({
            "student_id": sid, "program_id": program_id,
            "changed_at": terms[cohort_idx]["start_date"],
        })
        engagement = rng.gauss(1.0, 0.3)

        for t in terms[cohort_idx:]:
            # Some students switch programs (feeds the SCD2 snapshot).
            if t["term_id"] != terms[cohort_idx]["term_id"] and rng.random() < 0.03:
                program_id = rng.choice(PROGRAMS)[0]
                program_changes.append({
                    "student_id": sid, "program_id": program_id,
                    "changed_at": t["start_date"],
                })
            n_courses = 1 if part_time else 2
            picked = rng.sample(courses_by_program[program_id], n_courses)
            term_struggle = rng.random() < max(0.05, 0.25 - 0.15 * engagement)
            for c in picked:
                withdrew = rng.random() < (0.18 if term_struggle else 0.05)
                if withdrew:
                    grade = ""
                    status = "Withdrawn"
                else:
                    base = 3.2 if not term_struggle else 2.1
                    grade = round(min(4.0, max(0.0, rng.gauss(base, 0.6))), 1)
                    status = "Completed" if grade >= 1.0 else "Failed"
                enrollments.append({
                    "student_id": sid, "term_id": t["term_id"],
                    "course_id": c["course_id"], "credits_attempted": c["credits"],
                    "grade_points": grade, "status": status,
                })

            # Daily LMS activity: a finer grain than the term-level enrollment rows.
            start = dt.date.fromisoformat(t["start_date"])
            for d in range(TERM_WEEKS * 7):
                day = start + dt.timedelta(days=d)
                p_active = 0.55 * engagement * (0.6 if term_struggle else 1.0)
                if rng.random() < max(0.05, min(0.95, p_active)):
                    activity.append({
                        "student_id": sid, "activity_date": day.isoformat(),
                        "logins": rng.randint(1, 4),
                        "minutes_active": max(1, int(rng.gauss(45 * engagement, 20))),
                        "submissions": int(rng.random() < 0.15),
                    })

            if rng.random() < 0.35:
                note_id += 1
                kind = rng.choices(
                    list(NOTE_TEMPLATES),
                    weights=[3, 3, 2, 1] if term_struggle else [1, 1, 1, 4],
                )[0]
                notes.append({
                    "note_id": f"N{note_id:07d}", "student_id": sid,
                    "note_date": (start + dt.timedelta(days=rng.randint(0, 60))).isoformat(),
                    "note_text": rng.choice(NOTE_TEMPLATES[kind]),
                })

            if rng.random() > persist + (0.06 if not term_struggle else -0.12):
                break  # student stops out after this term

    write_csv(out / "programs.csv", [
        dict(zip(["program_id", "program_name", "school", "degree_level"], p)) for p in PROGRAMS
    ])
    write_csv(out / "terms.csv", terms)
    write_csv(out / "courses.csv", courses)
    write_csv(out / "students.csv", students)
    write_csv(out / "enrollments.csv", enrollments)
    write_csv(out / "lms_activity_daily.csv", activity)
    write_csv(out / "advising_notes.csv", notes)
    write_csv(out / "student_program_history.csv", program_changes)
    print(f"Wrote {len(students)} students, {len(enrollments)} enrollments, "
          f"{len(activity)} activity rows, {len(notes)} notes to {out}/")


def write_csv(path: Path, rows: list[dict]) -> None:
    with path.open("w", newline="") as f:
        writer = csv.DictWriter(f, fieldnames=list(rows[0]))
        writer.writeheader()
        writer.writerows(rows)


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--students", type=int, default=5000)
    parser.add_argument("--out", type=Path, default=Path("data"))
    parser.add_argument("--seed", type=int, default=42)
    args = parser.parse_args()
    generate(args.students, args.out, args.seed)


if __name__ == "__main__":
    main()

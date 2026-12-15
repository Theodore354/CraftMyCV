import 'index.dart';

const craftSampleCv = CvModel(
  fullName: 'Ama Mensah',
  email: 'ama@example.com',
  location: 'Accra, Ghana',
  phone: '',
  workExperience: [
    WorkEntry(
      jobTitle: 'Administrative Assistant Intern',
      company: 'BrightWorks Studio',
      start: 'Jun 2024',
      end: 'Aug 2024',
      responsibilities:
          'Organised meeting notes and prepared weekly updates for a five-person team.',
    ),
    WorkEntry(
      jobTitle: 'Volunteer Registration Lead',
      company: 'Campus Careers Fair',
      start: 'Feb 2024',
      end: 'Mar 2024',
      responsibilities:
          'Coordinated check-in for 80 attendees and briefed three volunteers.',
    ),
  ],
  education: [
    EducationEntry(
      degree: 'BSc Business Administration',
      institution: 'University of Ghana',
      start: 'Sep 2020',
      end: 'Jun 2024',
      description: 'Course project: designed a simple inventory tracker.',
    ),
  ],
  skills: ['Microsoft Excel', 'Event coordination', 'Written communication'],
);

const H = require("../helpers");
const { p, h1, h1Plain, Paragraph, TextRun, AlignmentType, CM } = H;

function ref(text) {
  return new Paragraph({
    alignment: AlignmentType.JUSTIFIED,
    spacing: { line: 360, lineRule: "auto", after: 160 },
    indent: { left: CM(1.2), hanging: CM(1.2) },
    children: [new TextRun({ text, font: H.FONT, size: 26 })],
  });
}

const tailieu = [
  h1("TÀI LIỆU THAM KHẢO"),
  ref("[1] World Health Organization, \"WHO guidelines on physical activity and sedentary behaviour\", 2020. Địa chỉ: https://www.who.int/publications/i/item/9789240015128"),
  ref("[2] Google, \"Flutter documentation\". Địa chỉ: https://docs.flutter.dev/"),
  ref("[3] PostgreSQL Global Development Group, \"PostgreSQL Documentation\". Địa chỉ: https://www.postgresql.org/docs/"),
  ref("[4] VMware (Broadcom), \"Spring Boot Reference Documentation\". Địa chỉ: https://docs.spring.io/spring-boot/"),
  ref("[5] M. D. Mifflin, S. T. St Jeor, L. A. Hill, B. J. Scott, S. A. Daugherty, Y. O. Koh, \"A new predictive equation for resting energy expenditure in healthy individuals\", The American Journal of Clinical Nutrition, vol. 51, no. 2, 1990, tr. 241-247."),
  ref("[6] B. E. Ainsworth et al., \"2011 Compendium of Physical Activities: a second update of codes and MET values\", Medicine & Science in Sports & Exercise, vol. 43, no. 8, 2011, tr. 1575-1581."),
  ref("[7] C. L. Tudor-Locke, D. R. Bassett Jr., \"How many steps/day are enough? Preliminary pedometer indices for public health\", Sports Medicine, vol. 34, no. 1, 2004, tr. 1-8."),
  ref("[8] IETF, M. Jones, J. Bradley, N. Sakimura, \"RFC 7519 - JSON Web Token (JWT)\", 2015. Địa chỉ: https://datatracker.ietf.org/doc/html/rfc7519"),
  ref("[9] Anthropic, \"Claude Documentation\". Địa chỉ: https://docs.anthropic.com/"),
  ref("[10] Amazon Web Services, \"Amazon EC2, Amazon RDS and Amazon SES Documentation\". Địa chỉ: https://docs.aws.amazon.com/"),
  ref("[11] Google, \"Android Developers - Sensors Overview (TYPE_STEP_COUNTER)\". Địa chỉ: https://developer.android.com/guide/topics/sensors/sensors_motion"),
  ref("[12] Let's Encrypt, \"Certbot Documentation\". Địa chỉ: https://eff-certbot.readthedocs.io/"),
];

module.exports = { tailieu };

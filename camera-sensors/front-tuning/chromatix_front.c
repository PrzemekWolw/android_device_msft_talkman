/* The front camera chromatix: the rear's container (chromatix_lib.c) with the
 * two option macros of the front payloads (data/chx_front_*.inc).
 *
 * TALKMAN_FRONT_CCM(i, donor)
 *   VFE payloads, colour matrix entry i.  With TALKMAN_FRONT_CCM_HEADER (a
 *   header that gen-front-ccm.py writes into the build output from the
 *   private DCC) every entry becomes TALKMAN_FRONT_DCC_CCM; without it the
 *   donor's matrix stays.
 *
 * TALKMAN_FRONT_LIN(channel, donor start, donor knee)
 *   common payload, linearization knee inputs.  With TALKMAN_FRONT_BLACK_R,
 *   _GR, _GB and _B (12-bit) each ladder is shifted so it starts at that
 *   channel's black level, keeping the donor's segment widths: the rear's
 *   lin_shift(), done by the compiler.  Without them the donor's ladder stays.
 */
#ifdef TALKMAN_FRONT_CCM_HEADER
#include TALKMAN_FRONT_CCM_HEADER
#define TALKMAN_FRONT_CCM(i, ...) TALKMAN_FRONT_DCC_CCM
#else
#define TALKMAN_FRONT_CCM(i, ...) __VA_ARGS__
#endif

#ifdef TALKMAN_FRONT_BLACK_R
#define TALKMAN_FRONT_LIN(ch, start, v) \
	((v) - (start) + TALKMAN_FRONT_BLACK_##ch)
#else
#define TALKMAN_FRONT_LIN(ch, start, v) (v)
#endif

#include "chromatix_lib.c"

#ifdef TALKMAN_FRONT_BLACK_R
/* The VFE packs the knees as 12-bit fields: a ladder pushed past 4095 would
 * wrap and invert the curve.  TALKMAN_FRONT_LIN_SPAN (the widest donor
 * ladder) is written into chx_front_common.inc by the generator. */
#define TALKMAN_FRONT_BLACK_OK(x) ((x) >= 0 && (x) + TALKMAN_FRONT_LIN_SPAN <= 4095)
CHX_STATIC_ASSERT(TALKMAN_FRONT_BLACK_OK(TALKMAN_FRONT_BLACK_R) &&
                  TALKMAN_FRONT_BLACK_OK(TALKMAN_FRONT_BLACK_GR) &&
                  TALKMAN_FRONT_BLACK_OK(TALKMAN_FRONT_BLACK_GB) &&
                  TALKMAN_FRONT_BLACK_OK(TALKMAN_FRONT_BLACK_B),
                  front_black_level_in_range);
#endif

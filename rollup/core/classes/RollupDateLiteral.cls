@SuppressWarnings('PMD.ExcessiveClassLength,PMD.FieldDeclarationsShouldBeAtStart,PMD.PropertyNamingConventions')
public without sharing abstract class RollupDateLiteral {
  private static final Pattern RELATIVE_LITERAL_PATTERN {
    get {
      RELATIVE_LITERAL_PATTERN = RELATIVE_LITERAL_PATTERN ??
        Pattern.compile('(LAST_|NEXT_|)N_(DAYS|WEEKS|MONTHS|YEARS|QUARTERS|FISCAL_QUARTERS|FISCAL_YEARS)(|_AGO):\\s?\\d*');
      return RELATIVE_LITERAL_PATTERN;
    }
    set;
  }
  private static final Pattern DATE_FUNCTION_PATTERN {
    get {
      DATE_FUNCTION_PATTERN = DATE_FUNCTION_PATTERN ??
        Pattern.compile(
          '(CALENDAR_MONTH|CALENDAR_QUARTER|CALENDAR_YEAR|DAY_IN_MONTH|DAY_IN_WEEK|DAY_IN_YEAR|DAY_ONLY|FISCAL_MONTH|' +
          'FISCAL_QUARTER|FISCAL_YEAR|HOUR_IN_DAY|WEEK_IN_MONTH|WEEK_IN_YEAR)\\(.+?\\)'
        );
      return DATE_FUNCTION_PATTERN;
    }
    set;
  }

  private static Time START_TIME {
    get {
      return Time.newInstance(0, 0, 0, 0);
    }
  }

  private static Time END_TIME {
    get {
      return Time.newInstance(23, 59, 59, 999);
    }
  }

  private static Datetime nowOverride;

  @TestVisible
  private static void setNow(Datetime referenceTime) {
    nowOverride = referenceTime;
  }

  private static Date getToday() {
    return (nowOverride ?? System.now()).date();
  }

  private static Datetime START_OF_TODAY {
    get {
      return Datetime.newInstance(getToday().year(), getToday().month(), getToday().day());
    }
  }

  private static final FiscalInfo FISCAL_INFO {
    get {
      FISCAL_INFO = FISCAL_INFO ?? getFiscalInfo();
      return FISCAL_INFO;
    }
    set;
  }

  protected Datetime ref;
  protected Datetime bound;

  private static final Map<String, Type> KEY_TO_DATE_LITERAL {
    get {
      KEY_TO_DATE_LITERAL = KEY_TO_DATE_LITERAL ??
        new Map<String, Type>{
          'YESTERDAY' => YesterdayLiteral.class,
          'TODAY' => TodayLiteral.class,
          'TOMORROW' => TomorrowLiteral.class,
          'LAST_WEEK' => LastWeekLiteral.class,
          'THIS_WEEK' => ThisWeekLiteral.class,
          'NEXT_WEEK' => NextWeekLiteral.class,
          'LAST_MONTH' => LastMonthLiteral.class,
          'THIS_MONTH' => ThisMonthLiteral.class,
          'NEXT_MONTH' => NextMonthLiteral.class,
          'LAST_90_DAYS' => Last90DaysLiteral.class,
          'NEXT_90_DAYS' => Next90DaysLiteral.class,
          'LAST_N_DAYS' => LastNDaysLiteral.class,
          'N_DAYS_AGO' => NDaysAgoLiteral.class,
          'NEXT_N_DAYS' => NextNDaysLiteral.class,
          'LAST_N_WEEKS' => LastNWeeksLiteral.class,
          'N_WEEKS_AGO' => NWeeksAgoLiteral.class,
          'NEXT_N_WEEKS' => NextNWeeksLiteral.class,
          'LAST_N_MONTHS' => LastNMonthsLiteral.class,
          'N_MONTHS_AGO' => NMonthsAgoLiteral.class,
          'NEXT_N_MONTHS' => NextNMonthsLiteral.class,
          'LAST_QUARTER' => LastQuarterLiteral.class,
          'THIS_QUARTER' => ThisQuarterLiteral.class,
          'NEXT_QUARTER' => NextQuarterLiteral.class,
          'LAST_N_QUARTERS' => LastNQuartersLiteral.class,
          'N_QUARTERS_AGO' => NQuartersAgoLiteral.class,
          'NEXT_N_QUARTERS' => NextNQuartersLiteral.class,
          'THIS_YEAR' => ThisYearLiteral.class,
          'LAST_YEAR' => LastYearLiteral.class,
          'NEXT_YEAR' => NextYearLiteral.class,
          'LAST_N_YEARS' => LastNYearsLiteral.class,
          'N_YEARS_AGO' => NYearsAgoLiteral.class,
          'NEXT_N_YEARS' => NextNYearsLiteral.class,
          'LAST_FISCAL_QUARTER' => LastFiscalQuarterLiteral.class,
          'THIS_FISCAL_QUARTER' => ThisFiscalQuarterLiteral.class,
          'NEXT_FISCAL_QUARTER' => NextFiscalQuarterLiteral.class,
          'LAST_N_FISCAL_QUARTERS' => LastNFiscalQuartersLiteral.class,
          'N_FISCAL_QUARTERS_AGO' => NFiscalQuartersAgoLiteral.class,
          'NEXT_N_FISCAL_QUARTERS' => NextNFiscalQuartersLiteral.class,
          'LAST_FISCAL_YEAR' => LastFiscalYearLiteral.class,
          'THIS_FISCAL_YEAR' => ThisFiscalYearLiteral.class,
          'NEXT_FISCAL_YEAR' => NextFiscalYearLiteral.class,
          'LAST_N_FISCAL_YEARS' => LastNFiscalYearsLiteral.class,
          'N_FISCAL_YEARS_AGO' => NFiscalYearsAgoLiteral.class,
          'NEXT_N_FISCAL_YEARS' => NextNFiscalYearsLiteral.class,
          // Functions
          'CALENDAR_MONTH(' => CalendarMonthFunctionLiteral.class,
          'CALENDAR_YEAR(' => CalendarYearFunctionLiteral.class,
          'CALENDAR_QUARTER(' => CalendarQuarterFunctionLiteral.class,
          'DAY_IN_MONTH(' => DayInMonthFunctionLiteral.class,
          'DAY_IN_WEEK(' => DayInWeekFunctionLiteral.class,
          'DAY_IN_YEAR(' => DayInYearFunctionLiteral.class,
          'DAY_ONLY(' => DayOnlyFunctionLiteral.class,
          'FISCAL_MONTH(' => FiscalMonthFunctionLiteral.class,
          'FISCAL_QUARTER(' => FiscalQuarterFunctionLiteral.class,
          'FISCAL_YEAR(' => FiscalYearFunctionLiteral.class,
          'HOUR_IN_DAY(' => HourInDayFunctionLiteral.class,
          'WEEK_IN_MONTH(' => WeekInMonthFunctionLiteral.class,
          'WEEK_IN_YEAR(' => WeekInYearFunctionLiteral.class
        };
      return KEY_TO_DATE_LITERAL;
    }
    set;
  }

  private static final Set<String> LOCALES_WITH_START_TIME_BOUNDARY {
    get {
      LOCALES_WITH_START_TIME_BOUNDARY = LOCALES_WITH_START_TIME_BOUNDARY ??
        new Set<String>{
          'zh_MY',
          'yo_BJ',
          'vi_VN',
          'uz_LATN_UZ',
          'uk_UA',
          'tr_TR',
          'tg_TJ',
          'ta_LK',
          'sv_SE',
          'sr_RS',
          'sr_CS',
          'sr_BA',
          'sq_AL',
          'so_SO',
          'so_DJ',
          'sl_SI',
          'sk_SK',
          'sh_ME',
          'sh_CS',
          'sh_BA',
          'ru_UA',
          'ru_RU',
          'ru_PL',
          'ru_MD',
          'ru_LT',
          'ru_KZ',
          'ru_KG',
          'ru_BY',
          'ru_AM',
          'ro_RO',
          'ro_MD',
          'rn_BI',
          'rm_CH',
          'pt_ST',
          'pt_CV',
          'pt_AO',
          'ps_AF',
          'pl_PL',
          'no_NO',
          'nl_SR',
          'nl_NL',
          'nl_BE',
          'nl_AW',
          'ms_MY',
          'ms_BN',
          'mk_MK',
          'mi_NZ',
          'lv_LV',
          'lu_CD',
          'lt_LT',
          'lb_LU',
          'ky_KG',
          'kl_GL',
          'kk_KZ',
          'ka_GE',
          'it_IT',
          'it_CH',
          'is_IS',
          'hy_AM',
          'hu_HU',
          'ht_HT',
          'hr_HR',
          'ga_IE',
          'fr_WF',
          'fr_MR',
          'fr_MC',
          'fr_MA',
          'fr_LU',
          'fr_KM',
          'fr_HT',
          'fr_GN',
          'fr_FR',
          'fr_CH',
          'fr_BE',
          'fi_FI',
          'eu_ES',
          'et_EE',
          'es_UY',
          'es_ES',
          'es_EC',
          'es_CR',
          'es_CL',
          'es_BO',
          'es_AR',
          'en_VU',
          'en_UG',
          'en_TZ',
          'en_TO',
          'en_SZ',
          'en_SX',
          'en_SL',
          'en_SH',
          'en_SC',
          'en_SB',
          'en_RW',
          'en_PG',
          'en_NZ',
          'en_NL',
          'en_NG',
          'en_NA',
          'en_MY',
          'en_MW',
          'en_MU',
          'en_MG',
          'en_LR',
          'en_KY',
          'en_IT',
          'en_IN',
          'en_IE',
          'en_GY',
          'en_GM',
          'en_GI',
          'en_GH',
          'en_GB',
          'en_FK',
          'en_FJ',
          'en_ER',
          'en_DE',
          'en_CY',
          'en_CM',
          'en_BM',
          'en_BE',
          'en_BB',
          'en_AU',
          'en_AE',
          'el_GR',
          'el_CY',
          'de_LU',
          'de_DE',
          'de_CH',
          'de_BE',
          'de_AT',
          'da_DK',
          'cy_GB',
          'cs_CZ',
          'ca_ES',
          'bs_BA',
          'bg_BG',
          'be_BY',
          'az_AZ',
          'ar_TN',
          'ar_QA',
          'ar_OM',
          'ar_MA',
          'ar_LY',
          'ar_LB',
          'ar_KW',
          'ar_JO',
          'ar_IQ',
          'ar_EG',
          'ar_DZ',
          'ar_BH',
          'ar_AE'
        };
      return LOCALES_WITH_START_TIME_BOUNDARY;
    }
    set;
  }

  public static Boolean isSoqlDateFunction(String val) {
    return DATE_FUNCTION_PATTERN.matcher(val).matches();
  }

  public static Boolean isDateLiteral(String key) {
    return KEY_TO_DATE_LITERAL.containsKey(key) || RELATIVE_LITERAL_PATTERN.matcher(key).matches();
  }

  public static RollupDateLiteral get(String key) {
    List<String> possibleDynamicValues = key.split(':');
    RollupDateLiteral literal = getLazyLoadedLiteral(possibleDynamicValues[0], possibleDynamicValues.size() > 1 ? possibleDynamicValues[1].trim() : '');
    return literal;
  }

  public static RollupDateLiteral getFunction(String key, String val) {
    return getLazyLoadedLiteral(key.substringBefore('(') + '(', val);
  }

  private static RollupDateLiteral getLazyLoadedLiteral(String dictionaryKey, String possibleDynamicValue) {
    Type literalType = KEY_TO_DATE_LITERAL.get(dictionaryKey);
    RollupDateLiteral literal = (RollupDateLiteral) literalType.newInstance();
    literal.setDynamicValue(possibleDynamicValue);
    return literal;
  }

  private static Datetime getRelativeDatetime(Date relativeDate, Time relativeTime) {
    return Datetime.newInstance(relativeDate, relativeTime);
  }

  @SuppressWarnings('PMD.ApexCRUDViolation')
  private static FiscalInfo getFiscalInfo() {
    FiscalInfo fiscalInfo = new FiscalInfo();
    List<SObject> fiscalPeriods = new List<SObject>();
    try {
      fiscalPeriods = new RollupRepository()
        .setQuery(
          '''
        SELECT StartDate, EndDate, Type
        FROM Period
        WHERE (Type = 'Quarter' AND EndDate = THIS_FISCAL_QUARTER) OR (Type = 'Year' AND EndDate >= THIS_FISCAL_YEAR AND EndDate <= THIS_FISCAL_YEAR)
      '''
            .trim()
        )
        .get();
    } catch (Exception ex) {
      RollupLogger.Instance.log('Falling back to fiscal defaults due to error performing fiscal info query: ' + ex.getMessage(), System.LoggingLevel.WARN);
    }
    for (SObject fiscalPeriod : fiscalPeriods) {
      String type = (String) fiscalPeriod.get('Type');
      if (type == 'Year') {
        fiscalInfo.FiscalYearStartDate = (Date) fiscalPeriod.get('StartDate');
        fiscalInfo.FiscalYearEndDate = (Date) fiscalPeriod.get('EndDate');
      } else if (type == 'Quarter') {
        fiscalInfo.CurrentQuarterStartDate = (Date) fiscalPeriod.get('StartDate');
        fiscalInfo.CurrentQuarterEndDate = (Date) fiscalPeriod.get('EndDate');
      }
    }
    if (fiscalInfo.FiscalYearStartDate == null) {
      Integer year = getToday().year();
      fiscalInfo.FiscalYearStartDate = Date.newInstance(year, 1, 1);
      fiscalInfo.FiscalYearEndDate = Date.newInstance(year, 12, 31);
      fiscalInfo.CurrentQuarterStartDate = Date.newInstance(year, getCurrentQuarterStartMonth(), 1);
      fiscalInfo.CurrentQuarterEndDate = getNextQuarterStart().addDays(-1);
    }
    return fiscalInfo;
  }

  private static Integer getQuarter(Integer month) {
    Integer calendarQuarter;
    switch on month {
      when 1, 2, 3 {
        calendarQuarter = 1;
      }
      when 4, 5, 6 {
        calendarQuarter = 2;
      }
      when 7, 8, 9 {
        calendarQuarter = 3;
      }
      when else {
        calendarQuarter = 4;
      }
    }
    return calendarQuarter;
  }

  private static Integer getCurrentQuarter() {
    return getQuarter(START_OF_TODAY.month());
  }

  private static Integer getCurrentQuarterStartMonth() {
    Integer currentQuarter = getCurrentQuarter();
    Integer quarterStartMonth;
    switch on currentQuarter {
      when 1 {
        quarterStartMonth = 1;
      }
      when 2 {
        quarterStartMonth = 4;
      }
      when 3 {
        quarterStartMonth = 7;
      }
      when else {
        quarterStartMonth = 10;
      }
    }
    return quarterStartMonth;
  }

  private static Date getPriorQuarterStart() {
    Integer currentQuarterStartMonth = getCurrentQuarterStartMonth();
    Boolean isFirstQuarter = currentQuarterStartMonth == 1;
    return Date.newInstance(getToday().year() - (isFirstQuarter ? 1 : 0), isFirstQuarter ? 10 : (currentQuarterStartMonth - 3), 1);
  }

  private static Date getNextQuarterStart() {
    Integer currentQuarterStartMonth = getCurrentQuarterStartMonth();
    Integer nextQuarterStartMonth = currentQuarterStartMonth == 10 ? 1 : currentQuarterStartMonth + 3;
    Integer yearForNextQuarterOffset = nextQuarterStartMonth == 1 ? 1 : 0;
    return Date.newInstance(getToday().year() + yearForNextQuarterOffset, nextQuarterStartMonth, 1);
  }

  public Boolean matches(Object val, String comparison) {
    Object castValue;
    // "The exact start and stop of the range depends on the date literal and the locale of the user sending the query."
    if (val == null) {
      return this.getEquals(comparison, false);
    } else if (val instanceof Date) {
      castValue = val;
    } else {
      // ensure we are in local time, and not UTC
      castValue = Datetime.newInstance(((Datetime) val).getTime());
    }

    switch on comparison {
      when '=', '!=' {
        return this.getEquals(comparison, this.isEqualTo(castValue));
      }
      when '>=', '>' {
        return comparison == '>=' ? this.isGreaterThan(castValue) || this.isEqualTo(castValue) : this.isGreaterThan(castValue);
      }
      when '<=', '<' {
        return comparison == '<=' ? this.isLessThan(castValue) || this.isEqualTo(castValue) : this.isLessThan(castValue);
      }
      when else {
        return false;
      }
    }
  }

  public virtual override String toString() {
    return 'ref: ' + this.ref + ' | bound: ' + this.bound;
  }

  protected virtual Boolean isEqualTo(Object val) {
    if (val instanceof Date) {
      Date dateVal = (Date) val;
      return this.ref.date() <= dateVal && dateVal <= this.bound.date();
    }
    Datetime datetimeVal = (Datetime) val;
    return this.ref <= datetimeVal && datetimeVal <= this.bound;
  }

  protected virtual Boolean isGreaterThan(Object val) {
    if (val instanceof Date) {
      Date dateVal = (Date) val;
      return dateVal > this.bound.date() && dateVal > this.ref.date();
    }
    Datetime datetimeVal = (Datetime) val;
    return datetimeVal > this.bound && datetimeVal > this.ref;
  }

  protected virtual Boolean isLessThan(Object val) {
    if (val instanceof Date) {
      Date dateVal = (Date) val;
      return dateVal < this.bound.date() && dateVal < this.ref.date();
    }
    Datetime datetimeVal = (Datetime) val;
    return datetimeVal < this.bound && datetimeVal < this.ref;
  }

  @SuppressWarnings('PMD.EmptyStatementBlock')
  protected virtual void setDynamicValue(String num) {
  }

  private Boolean getEquals(String comparison, Boolean val) {
    return comparison == '=' ? val : !val;
  }

  private Date getTimezoneSafeEndOfMonth(Datetime startOfMonthRef) {
    // Not every timezone returns the last day of the month when adding a month initially
    return Date.newinstance(startOfMonthRef.year(), startOfMonthRef.month() + 1, 1).addDays(-1);
  }

  private class FiscalInfo {
    public Date CurrentQuarterStartDate { get; set; }
    public Date CurrentQuarterEndDate { get; set; }
    public Date FiscalYearStartDate { get; set; }
    public Date FiscalYearEndDate { get; set; }
  }

  private class YesterdayLiteral extends RollupDateLiteral {
    public YesterdayLiteral() {
      this.ref = getRelativeDatetime(getToday().addDays(-1), START_TIME);
      this.bound = getRelativeDatetime(this.ref.date(), END_TIME);
    }
  }

  private class TodayLiteral extends RollupDateLiteral {
    public TodayLiteral() {
      this.ref = START_OF_TODAY;
      this.bound = getRelativeDatetime(this.ref.date(), END_TIME);
    }
  }

  private class TomorrowLiteral extends RollupDateLiteral {
    public TomorrowLiteral() {
      this.ref = getRelativeDatetime(getToday().addDays(1), START_TIME);
      this.bound = getRelativeDatetime(this.ref.date(), END_TIME);
    }
  }

  /**
   * Starts 00:00:00 on the first day of the week before the most recent first day of the week and continues for seven full days.
   * Your locale determines the first day of the week.
   */
  private class LastWeekLiteral extends RollupDateLiteral {
    public LastWeekLiteral() {
      this.bound = getRelativeDatetime(getToday().toStartOfWeek().addDays(-1), END_TIME);
      this.ref = getRelativeDatetime(this.bound.date().addDays(-6), START_TIME);
    }
  }

  /**
   * Starts 00:00:00 on the most recent first day of the week on or before the current day and continues for seven full days.
   * Your locale determines the first day of the week.
   */
  private class ThisWeekLiteral extends RollupDateLiteral {
    public ThisWeekLiteral() {
      this.ref = getRelativeDatetime(getToday().toStartOfWeek(), START_TIME);
      this.bound = getRelativeDatetime(this.ref.date().addDays(6), END_TIME);
    }
  }

  /**
   * Starts 00:00:00 on the most recent first day of the week after the current day and continues for seven full days.
   * Your locale determines the first day of the week.
   */
  private class NextWeekLiteral extends RollupDateLiteral {
    public NextWeekLiteral() {
      Date reference = getToday().toStartOfWeek();
      this.ref = getRelativeDatetime(reference.addDays(7), START_TIME);
      this.bound = getRelativeDatetime(reference.addDays(13), END_TIME);
    }
  }

  /**
   * Starts 00:00:00 on the first day of the month before the current day and continues for all the days of that month.
   */
  private class LastMonthLiteral extends RollupDateLiteral {
    public LastMonthLiteral() {
      this.ref = getRelativeDatetime(getToday().addMonths(-1).toStartOfMonth(), START_TIME);
      this.bound = getRelativeDatetime(this.getTimezoneSafeEndOfMonth(this.ref), END_TIME);
    }
  }

  /**
   * Starts 00:00:00 on the first day of the month that the current day is in and continues for all the days of that month.
   */
  private class ThisMonthLiteral extends RollupDateLiteral {
    public ThisMonthLiteral() {
      this.ref = getRelativeDatetime(getToday().toStartOfMonth(), START_TIME);
      this.bound = getRelativeDatetime(this.getTimezoneSafeEndOfMonth(this.ref), END_TIME);
    }
  }

  /**
   * Starts 00:00:00 on the first day of the month after the month that the current day is in and continues for all the days of that month.
   */
  private class NextMonthLiteral extends RollupDateLiteral {
    public NextMonthLiteral() {
      this.ref = getRelativeDatetime(getToday().toStartOfMonth().addMonths(1), START_TIME);
      this.bound = getRelativeDatetime(this.getTimezoneSafeEndOfMonth(this.ref), END_TIME);
    }
  }

  /**
   * Starts with the current day and continues for the past 90 days.
   * This includes the current day, not just previous days. So it includes 91 days in total.
   */
  private class Last90DaysLiteral extends RollupDateLiteral {
    public Last90DaysLiteral() {
      this.bound = getRelativeDatetime(START_OF_TODAY.date(), END_TIME);
      this.ref = getRelativeDatetime(this.bound.date().addDays(-90), START_TIME);
    }
  }

  /**
   * Starts 00:00:00 of the next day and continues for the next 90 days.
   */
  private class Next90DaysLiteral extends RollupDateLiteral {
    public Next90DaysLiteral() {
      this.ref = getRelativeDatetime(getToday().addDays(1), START_TIME);
      this.bound = getRelativeDatetime(START_OF_TODAY.date().addDays(90), END_TIME);
    }
  }

  /**
   * For the number n provided, starts with the current day and continues for the past n days.
   * This includes the current day, not just previous days. For example, LAST_N_DAYS:1 includes yesterday and today.
   */
  private class LastNDaysLiteral extends RollupDateLiteral {
    protected override void setDynamicValue(String num) {
      Integer dateRange = Integer.valueOf(num);
      this.bound = getRelativeDatetime(getToday(), END_TIME); // includes all of today
      this.ref = getRelativeDatetime(getToday().addDays(-(dateRange + 1)), END_TIME);
    }
  }

  /**
   * For the number n provided, creates a fixed bound set n days in the past
   */
  private class NDaysAgoLiteral extends RollupDateLiteral {
    protected override void setDynamicValue(String num) {
      Integer dateRange = Integer.valueOf(num);
      Date nDaysAgo = getToday().addDays(-dateRange);
      this.ref = getRelativeDatetime(nDaysAgo, START_TIME);
      this.bound = getRelativeDatetime(nDaysAgo, END_TIME);
    }
  }

  /**
   * For the number n provided, starts 00:00:00 of the next day and continues for the next n days.
   * This does not include the current day. For example, NEXT_N_DAYS:1 is equivalent to TOMORROW.
   */
  private class NextNDaysLiteral extends RollupDateLiteral {
    protected override void setDynamicValue(String num) {
      Integer dateRange = Integer.valueOf(num);
      this.ref = getRelativeDatetime(getToday().addDays(1), START_TIME); // excludes today
      this.bound = getRelativeDatetime(START_OF_TODAY.date().addDays(dateRange), END_TIME);
    }
  }

  /**
   * For the number n provided, starts 00:00:00 of the last day of the previous week and continues for the past n weeks.
   */
  private class LastNWeeksLiteral extends RollupDateLiteral {
    protected override void setDynamicValue(String num) {
      Integer dateRange = Integer.valueOf(num);
      this.bound = getRelativeDatetime(START_OF_TODAY.date().toStartOfWeek().addDays(-1), END_TIME);
      this.ref = getRelativeDatetime(this.bound.date().addDays(-1 * 7 * dateRange).addDays(1), START_TIME);
    }
  }

  /**
   * For the number n provided, creates a fixed week bound set n weeks ago in the past
   */
  private class NWeeksAgoLiteral extends RollupDateLiteral {
    protected override void setDynamicValue(String num) {
      this.ref = getRelativeDatetime(getToday().toStartOfWeek().addDays(-7 * Integer.valueOf(num)), START_TIME);
      this.bound = getRelativeDatetime(this.ref.date().addDays(6), END_TIME);
    }
  }

  /**
   * For the number n provided, starts 00:00:00 of the first day of the next week and continues for the next n weeks.
   */
  private class NextNWeeksLiteral extends RollupDateLiteral {
    protected override void setDynamicValue(String num) {
      Integer dateRange = Integer.valueOf(num);
      this.ref = getRelativeDatetime(getToday().toStartOfWeek().addDays(7), START_TIME);
      this.bound = getRelativeDatetime(this.ref.date().addDays(7 * dateRange).addDays(-1), END_TIME);
    }
  }

  /**
   * For the number n provided, starts 00:00:00 of the last day of the previous month and continues for the past n months.
   */
  private class LastNMonthsLiteral extends RollupDateLiteral {
    protected override void setDynamicValue(String num) {
      Integer dateRange = Integer.valueOf(num);
      Date lastDayPreviousMonth = getToday().toStartOfMonth().addDays(-1);
      this.bound = getRelativeDatetime(lastDayPreviousMonth, END_TIME);
      this.ref = getRelativeDatetime(lastDayPreviousMonth.toStartOfMonth().addMonths(-(dateRange - 1)), START_TIME);
    }
  }

  /**
   * For the number n provided, creates a fixed month bound set n months ago in the past
   */
  private class NMonthsAgoLiteral extends RollupDateLiteral {
    protected override void setDynamicValue(String num) {
      Integer dateRange = Integer.valueOf(num);
      this.ref = getRelativeDatetime(getToday().toStartOfMonth().addMonths(-dateRange), START_TIME);
      this.bound = getRelativeDatetime(this.ref.date().addMonths(1).addDays(-1), END_TIME);
    }
  }

  /**
   * For the number n provided, starts 00:00:00 of the first day of the next month and continues for the next n months.
   */
  private class NextNMonthsLiteral extends RollupDateLiteral {
    protected override void setDynamicValue(String num) {
      Integer dateRange = Integer.valueOf(num);
      this.ref = getRelativeDatetime(getToday().toStartOfMonth().addMonths(1), START_TIME);
      Date lastDayOfRange = this.ref.date().addMonths(dateRange).addDays(-1);
      this.bound = getRelativeDatetime(lastDayOfRange, END_TIME);
    }
  }

  /**
   * Starts 00:00:00 of the previous quarter and continues to the end of that quarter.
   */
  private virtual class LastQuarterLiteral extends RollupDateLiteral {
    public LastQuarterLiteral() {
      Date lastQuarterStart = this.getLastQuarterStart();
      this.ref = getRelativeDatetime(lastQuarterStart, START_TIME);
      this.bound = getRelativeDatetime(lastQuarterStart.addMonths(3).addDays(-1), END_TIME);
    }

    protected virtual Date getLastQuarterStart() {
      return getPriorQuarterStart();
    }
  }

  /**
   * Starts 00:00:00 of the current quarter and continues to the end of the current quarter.
   */
  private virtual class ThisQuarterLiteral extends RollupDateLiteral {
    public ThisQuarterLiteral() {
      Date thisQuarterStart = this.getThisQuarterStart();
      this.ref = getRelativeDatetime(thisQuarterStart, START_TIME);
      this.bound = getRelativeDatetime(thisQuarterStart.addMonths(3).addDays(-1), END_TIME);
    }

    protected virtual Date getThisQuarterStart() {
      return Date.newInstance(getToday().year(), getCurrentQuarterStartMonth(), 1);
    }
  }

  /**
   * Starts 00:00:00 of the next quarter and continues to the end of that quarter.
   */
  private virtual class NextQuarterLiteral extends RollupDateLiteral {
    public NextQuarterLiteral() {
      Date nextQuarterStart = this.getNextQuarterDate();
      this.ref = getRelativeDatetime(nextQuarterStart, START_TIME);
      this.bound = getRelativeDatetime(nextQuarterStart.addMonths(3).addDays(-1), END_TIME);
    }

    protected virtual Date getNextQuarterDate() {
      return getNextQuarterStart();
    }
  }

  /**
   * Starts 00:00:00 of the previous quarter and continues to the end of the previous nth quarter.
   */
  private virtual class LastNQuartersLiteral extends RollupDateLiteral {
    protected override void setDynamicValue(String num) {
      Integer quarterRange = Integer.valueOf(num);
      Date currentQuarterStart = this.getLastQuarterStart();
      this.bound = getRelativeDatetime(currentQuarterStart.addDays(-1), END_TIME);
      this.ref = getRelativeDatetime(currentQuarterStart.addMonths(-3 * quarterRange), START_TIME);
    }

    protected virtual Date getLastQuarterStart() {
      return Date.newInstance(getToday().year(), getCurrentQuarterStartMonth(), 1);
    }
  }

  /**
   * For the number n provided, creates a fixed quarter bound set n quarters ago in the past
   */
  private class NQuartersAgoLiteral extends RollupDateLiteral {
    protected override void setDynamicValue(String num) {
      Integer quarterRange = Integer.valueOf(num);
      Date relativeQuarterStart = Date.newInstance(getToday().year(), getCurrentQuarterStartMonth(), 1).addMonths(-quarterRange * 3);
      this.ref = getRelativeDatetime(relativeQuarterStart, START_TIME);
      this.bound = getRelativeDatetime(relativeQuarterStart.addMonths(3).addDays(-1), END_TIME);
    }
  }

  /**
   * Starts 00:00:00 of the next quarter and continues to the end of the nth quarter.
   */
  private virtual class NextNQuartersLiteral extends RollupDateLiteral {
    protected override void setDynamicValue(String num) {
      Integer quarterRange = Integer.valueOf(num);
      this.ref = getRelativeDatetime(this.getNextQuarterDate(), START_TIME);
      this.bound = getRelativeDatetime(this.ref.date().addMonths(quarterRange * 3).addDays(-1), END_TIME);
    }

    protected virtual Date getNextQuarterDate() {
      return getNextQuarterStart();
    }
  }

  /**
   * Starts 00:00:00 on January 1 of the current year and continues through the end of December 31 of the current year.
   */
  private class ThisYearLiteral extends RollupDateLiteral {
    public ThisYearLiteral() {
      this.ref = Datetime.newInstance(getToday().year(), 1, 1);
      this.bound = getEndOfYear(getToday().year());
    }
  }

  /**
   * Starts 00:00:00 on January 1 of the previous year and continues through the end of December 31 of that year.
   */
  private class LastYearLiteral extends RollupDateLiteral {
    public LastYearLiteral() {
      Integer lastYearNumber = getToday().year() - 1;
      this.ref = Datetime.newInstance(lastYearNumber, 1, 1);
      this.bound = getEndOfYear(lastYearNumber);
    }
  }

  /**
   * Starts 00:00:00 on January 1 of the following year and continues through the end of December 31 of that year
   */
  private class NextYearLiteral extends RollupDateLiteral {
    public NextYearLiteral() {
      Integer nextYearNumber = getToday().year() + 1;
      this.ref = Datetime.newInstance(nextYearNumber, 1, 1);
      this.bound = getEndOfYear(nextYearNumber);
    }
  }

  /**
   * For the number n provided, starts 00:00:00 on January 1 of the previous year and continues through the end of December 31 of the previous nth year.
   */
  private virtual class LastNYearsLiteral extends RollupDateLiteral {
    protected override void setDynamicValue(String num) {
      Integer dateRange = Integer.valueOf(num);
      this.ref = getRelativeDatetime(this.getStartOfLastYear().addYears(-(dateRange - 1)), START_TIME);
      this.bound = getRelativeDatetime(this.ref.addYears(dateRange).date().addDays(-1), END_TIME);
    }

    protected virtual Date getStartOfLastYear() {
      return Date.newInstance(getToday().year() - 1, 1, 1);
    }
  }

  /**
   * For the number n provided, creates a fixed year bound set n years ago in the past
   */
  private class NYearsAgoLiteral extends RollupDateLiteral {
    protected override void setDynamicValue(String num) {
      Integer dateRange = Integer.valueOf(num);
      this.ref = getRelativeDatetime(Date.newInstance(getToday().year(), 1, 1).addYears(-dateRange), START_TIME);
      this.bound = getEndOfYear(this.ref.year());
    }
  }

  /**
   * Starts 00:00:00 on January 1 of the following year and continues through the end of December 31 of the nth year.
   */
  private virtual class NextNYearsLiteral extends RollupDateLiteral {
    protected override void setDynamicValue(String num) {
      Integer dateRange = Integer.valueOf(num);
      this.ref = getRelativeDatetime(this.getStartOfNextYear(), START_TIME);
      this.bound = getRelativeDatetime(this.ref.addYears(dateRange).date().addDays(-1), END_TIME);
    }

    protected virtual Date getStartOfNextYear() {
      return Date.newInstance(getToday().year() + 1, 1, 1);
    }
  }

  /**
   * Starts 00:00:00 on the first day of the last fiscal quarter and continues through the end of the last day of that fiscal quarter.
   */
  private class LastFiscalQuarterLiteral extends LastQuarterLiteral {
    protected override Date getLastQuarterStart() {
      return FISCAL_INFO.CurrentQuarterStartDate.addMonths(-3);
    }
  }

  /**
   * Starts 00:00:00 on the first day of the current fiscal quarter and continues through the end of the last day of the fiscal quarter.
   */
  private class ThisFiscalQuarterLiteral extends RollupDateLiteral {
    public ThisFiscalQuarterLiteral() {
      this.ref = getRelativeDatetime(FISCAL_INFO.CurrentQuarterStartDate, START_TIME);
      this.bound = getRelativeDatetime(FISCAL_INFO.CurrentQuarterEndDate, END_TIME);
    }
  }

  /**
   * Starts 00:00:00 on the first day of the next fiscal quarter and continues through the end of the last day of that fiscal quarter.
   */
  private class NextFiscalQuarterLiteral extends NextQuarterLiteral {
    protected override Date getNextQuarterDate() {
      return FISCAL_INFO.CurrentQuarterStartDate.addMonths(3);
    }
  }

  /**
   * Starts 00:00:00 on the first day of the last fiscal quarter and continues through the end of the last day of the previous nth fiscal quarter.
   */
  private class LastNFiscalQuartersLiteral extends LastNQuartersLiteral {
    protected override Date getLastQuarterStart() {
      return FISCAL_INFO.CurrentQuarterStartDate;
    }
  }

  /**
   * For the number n provided, creates a fixed fiscal quarter bound set n fiscal quarters ago in the past
   */
  private class NFiscalQuartersAgoLiteral extends RollupDateLiteral {
    protected override void setDynamicValue(String num) {
      Integer quarterRange = Integer.valueOf(num);
      this.ref = getRelativeDatetime(FISCAL_INFO.CurrentQuarterStartDate.addMonths(-3 * quarterRange), START_TIME);
      this.bound = getRelativeDatetime(this.ref.date().addMonths(3).addDays(-1), END_TIME);
    }
  }

  /**
   * Starts 00:00:00 on the first day of the next fiscal quarter and continues through the end of the last day of the nth fiscal quarter.
   */
  private class NextNFiscalQuartersLiteral extends NextNQuartersLiteral {
    protected override Date getNextQuarterDate() {
      return FISCAL_INFO.CurrentQuarterStartDate.addMonths(3);
    }
  }

  /**
   * Starts 00:00:00 on the first day of the last fiscal year and continues through the end of the last day of that fiscal year.
   */
  private class LastFiscalYearLiteral extends RollupDateLiteral {
    public LastFiscalYearLiteral() {
      this.ref = getRelativeDatetime(FISCAL_INFO.FiscalYearStartDate.addYears(-1), START_TIME);
      this.bound = getRelativeDatetime(FISCAL_INFO.FiscalYearStartDate.addDays(-1), END_TIME);
    }
  }

  /**
   * Starts 00:00:00 on the first day of the current fiscal year and continues through the end of the last day of the fiscal year.
   */
  private class ThisFiscalYearLiteral extends RollupDateLiteral {
    public ThisFiscalYearLiteral() {
      this.ref = getRelativeDatetime(FISCAL_INFO.FiscalYearStartDate, START_TIME);
      this.bound = getRelativeDatetime(this.ref.addYears(1).date().addDays(-1), END_TIME);
    }
  }

  /**
   * Starts 00:00:00 on the first day of the next fiscal year and continues through the end of the last day of that fiscal year.
   */
  private class NextFiscalYearLiteral extends RollupDateLiteral {
    public NextFiscalYearLiteral() {
      this.ref = getRelativeDatetime(FISCAL_INFO.FiscalYearStartDate.addYears(1), START_TIME);
      this.bound = getRelativeDatetime(this.ref.addYears(1).date().addDays(-1), END_TIME);
    }
  }

  /**
   * Starts 00:00:00 on the first day of the last fiscal year and continues through the end of the last day of the previous nth fiscal year.
   */
  private class LastNFiscalYearsLiteral extends LastNYearsLiteral {
    protected override Date getStartOfLastYear() {
      return FISCAL_INFO.FiscalYearStartDate.addYears(-1);
    }
  }

  /**
   * For the number n provided, creates a fixed fiscal year bound set n fiscal years ago in the past
   */
  private class NFiscalYearsAgoLiteral extends RollupDateLiteral {
    protected override void setDynamicValue(String num) {
      Integer yearRange = Integer.valueOf(num);
      this.ref = getRelativeDatetime(FISCAL_INFO.FiscalYearStartDate.addYears(-yearRange), START_TIME);
      this.bound = getRelativeDatetime(this.ref.addYears(1).date().addDays(-1), END_TIME);
    }
  }

  /**
   * Starts 00:00:00 on the first day of the next fiscal year and continues through the end of the last day of the nth fiscal year.
   */
  private class NextNFiscalYearsLiteral extends NextNYearsLiteral {
    protected override Date getStartOfNextYear() {
      return FISCAL_INFO.FiscalYearStartDate.addYears(1);
    }
  }

  /**
   * Function Section.
   */

  private abstract class FunctionLiteral extends RollupDateLiteral {
    protected Integer bound;
    protected Boolean wasDate = false;

    public override String toString() {
      return String.valueOf(this.bound);
    }

    protected override void setDynamicValue(String num) {
      this.bound = Integer.valueOf(num);
    }

    protected abstract Integer getComparisonNumber(Datetime val);

    protected override Boolean isEqualTo(Object val) {
      Datetime castVal = this.getTimezoneAdjustedDatetime(val);
      return this.bound == this.getComparisonNumber(castVal);
    }
    protected override Boolean isGreaterThan(Object val) {
      Datetime castVal = this.getTimezoneAdjustedDatetime(val);
      return this.bound < this.getComparisonNumber(castVal);
    }
    protected override Boolean isLessThan(Object val) {
      Datetime castVal = this.getTimezoneAdjustedDatetime(val);
      return this.bound > this.getComparisonNumber(castVal);
    }
    private Datetime getTimezoneAdjustedDatetime(Object val) {
      this.wasDate = val instanceof Date;
      if (this.wasDate) {
        val = Datetime.newInstanceGmt((Date) val, END_TIME);
      }
      return (Datetime) val;
    }
  }

  private class CalendarMonthFunctionLiteral extends FunctionLiteral {
    protected override Integer getComparisonNumber(Datetime val) {
      return val.monthGmt();
    }
  }

  private class CalendarYearFunctionLiteral extends FunctionLiteral {
    protected override Integer getComparisonNumber(Datetime val) {
      return getGregorianYearGmt(val);
    }
  }

  /**
   * SOQL compares CALENDAR_YEAR and FISCAL_YEAR against the Gregorian year, but yearGmt() of a Datetime constructed
   * or queried by a th_TH user reads the Buddhist era year. formatGmt with an explicit pattern shows the Gregorian year
   * in every locale
   */
  private static Integer getGregorianYearGmt(Datetime val) {
    return Integer.valueOf(val.formatGmt('yyyy'));
  }

  private class CalendarQuarterFunctionLiteral extends FunctionLiteral {
    protected override Integer getComparisonNumber(Datetime val) {
      return getQuarter(val.monthGmt());
    }
  }

  private class DayInMonthFunctionLiteral extends FunctionLiteral {
    protected override Integer getComparisonNumber(Datetime val) {
      return val.dayGmt();
    }
  }

  /**
   * _Most_ date literals are user locale-based, but this one is fixed according to the docs
   */
  private class DayInWeekFunctionLiteral extends FunctionLiteral {
    protected override Integer getComparisonNumber(Datetime val) {
      String dayInWeekName = getRelativeDatetime(val.dateGmt(), END_TIME).format('E');
      Integer offset = 0;
      switch on dayInWeekName {
        when 'Sun' {
          offset = 0;
        }
        when 'Mon' {
          offset = 1;
        }
        when 'Tue' {
          offset = 2;
        }
        when 'Wed' {
          offset = 3;
        }
        when 'Thu' {
          offset = 4;
        }
        when 'Fri' {
          offset = 5;
        }
        when 'Sat' {
          offset = 6;
        }
      }
      return offset + 1;
    }
  }

  private class DayInYearFunctionLiteral extends FunctionLiteral {
    protected override Integer getComparisonNumber(Datetime val) {
      return val.dayOfYearGmt();
    }
  }

  // there's always an exception to the rule!
  /** Returns a Date representing the day portion of a DateTime field. */
  private class DayOnlyFunctionLiteral extends RollupDateLiteral {
    protected override void setDynamicValue(String dateString) {
      Date day = Date.valueOf(dateString);
      this.ref = Datetime.newInstanceGmt(day, START_TIME);
      // the bound is the last instant of the GMT day, as it is for every other literal: midnight of the following day
      // is outside the range, so it matches > and not =
      this.bound = Datetime.newInstanceGmt(day, END_TIME);
    }
  }

  private class FiscalMonthFunctionLiteral extends FunctionLiteral {
    protected override Integer getComparisonNumber(Datetime val) {
      Integer yearDiff = FISCAL_INFO.FiscalYearStartDate.year() - val.yearGmt();
      if (yearDiff > 0) {
        val = val.addYears(yearDiff);
      }
      Integer monthsBetween = FISCAL_INFO.FiscalYearStartDate.monthsBetween(val.dateGmt()) + 1;
      return getFiscalMonthsOffset(monthsBetween);
    }
  }

  private static Integer getFiscalMonthsOffset(Integer monthsSinceFiscalStart) {
    if (Math.abs(monthsSinceFiscalStart) > 12) {
      monthsSinceFiscalStart = Math.mod(monthsSinceFiscalStart, 12);
    }
    if (monthsSinceFiscalStart == 0) {
      monthsSinceFiscalStart = 12;
    } else if (monthsSinceFiscalStart < 0) {
      monthsSinceFiscalStart = monthsSinceFiscalStart + 12;
    }
    return monthsSinceFiscalStart;
  }

  private class FiscalQuarterFunctionLiteral extends FunctionLiteral {
    protected override Integer getComparisonNumber(Datetime val) {
      Integer fiscalQuarter;
      Integer monthsSinceFiscalStart = getFiscalMonthsOffset(FISCAL_INFO.FiscalYearStartDate.monthsBetween(val.dateGmt()) + 1);
      if (monthsSinceFiscalStart == 0) {
        monthsSinceFiscalStart = 12;
      }
      switch on monthsSinceFiscalStart {
        when 1, 2, 3, -9, -10, -11 {
          fiscalQuarter = 1;
        }
        when 4, 5, 6, -6, -7, -8 {
          fiscalQuarter = 2;
        }
        when 7, 8, 9, -3, -4, -5 {
          fiscalQuarter = 3;
        }
        when 10, 11, 12, -1, -2, -12 {
          fiscalQuarter = 4;
        }
      }
      return fiscalQuarter;
    }
  }

  private class FiscalYearFunctionLiteral extends FunctionLiteral {
    protected override Integer getComparisonNumber(Datetime val) {
      Integer fiscalYear = getGregorianYearGmt(val);
      if (val.dateGmt() > FISCAL_INFO.FiscalYearEndDate) {
        fiscalYear++;
      } else if (
        val.monthGmt() >= FISCAL_INFO.FiscalYearStartDate.month() &&
        // Fiscal year is a cursed concept, in that start/ending in January
        // behaves completely differently than every other possible combo
        FISCAL_INFO.FiscalYearStartDate.month() != 1
      ) {
        fiscalYear++;
      }
      return fiscalYear;
    }
  }

  private class HourInDayFunctionLiteral extends FunctionLiteral {
    protected override Integer getComparisonNumber(Datetime val) {
      if (this.wasDate) {
        return this.bound;
      }
      return val.hourGmt();
    }
  }

  private class WeekInMonthFunctionLiteral extends FunctionLiteral {
    protected override Integer getComparisonNumber(Datetime val) {
      return getWeekNumber(val.day());
    }
  }

  private static Datetime getEndOfYear(Integer yearNumber) {
    return getRelativeDatetime(Date.newInstance(yearNumber, 12, 31), END_TIME);
  }

  private static Integer getWeekNumber(Integer dayNumber) {
    Integer currentWeek;
    if (dayNumber <= 7) {
      currentWeek = 1;
    } else if (dayNumber > 7 && dayNumber <= 14) {
      currentWeek = 2;
    } else if (dayNumber > 14 && dayNumber <= 21) {
      currentWeek = 3;
    } else if (dayNumber > 21 && dayNumber <= 28) {
      currentWeek = 4;
    } else {
      currentWeek = 5;
    }
    return currentWeek;
  }

  /**
   * The first week is from January 1 through January 7.
   */
  private class WeekInYearFunctionLiteral extends FunctionLiteral {
    protected override Integer getComparisonNumber(Datetime val) {
      return Integer.valueOf(val.format('w'));
    }
  }
}

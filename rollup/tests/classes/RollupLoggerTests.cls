@IsTest
private class RollupLoggerTests {
  static Boolean wasSaved = false;
  static Object localLogObject;
  static String locallogString;
  static LoggingLevel localLogLevel;

  @IsTest
  static void shouldLogUsingCustomLoggerWhenSupplied() {
    setup();

    RollupLogger.Instance.log('hi', System.LoggingLevel.DEBUG);

    Assert.areEqual('hi', locallogString);
    Assert.areEqual(System.LoggingLevel.DEBUG, localLogLevel);
  }

  @IsTest
  static void shouldLogCustomObjectWhenSupplied() {
    setup();
    Account acc = new Account();

    RollupLogger.Instance.log('hello', acc, System.LoggingLevel.FINE);

    Assert.areEqual('hello', locallogString);
    Assert.areEqual(acc, localLogObject);
    Assert.areEqual(System.LoggingLevel.FINE, localLogLevel);
  }

  @IsTest
  static void shouldSaveProperly() {
    setup();

    RollupLogger.Instance.save();

    Assert.areEqual(true, wasSaved);
  }

  @IsTest
  static void shouldGracefullyRecoverFromErrors() {
    setup();
    RollupPlugin.pluginMocks.add(new RollupPlugin__mdt(DeveloperName = 'Nonsense'));

    RollupLogger.Instance.save();

    System.assert(true, 'Should make it here');
  }

  @IsTest
  static void skipsSaveWhenDisabled() {
    setup();
    Rollup.defaultControl.IsRollupLoggingEnabled__c = false;

    RollupLogger.Instance.save();

    Assert.areEqual(false, wasSaved);
  }

  @IsTest
  static void updatesRollupControlForLoggers() {
    Rollup.defaultControl = new RollupControl__mdt(IsRollupLoggingEnabled__c = false);
    RollupPlugin.pluginMocks = new List<RollupPlugin__mdt>{ new RollupPlugin__mdt(DeveloperName = ControlUpdatingLogger.class.getName()) };

    RollupLogger.Instance.log('Should not be logged', System.LoggingLevel.DEBUG);
    Assert.areEqual('logging isn\'t enabled, further log messages paused unless otherwise re-activated', localLogString);

    RollupLogger.Instance.updateRollupControl(new RollupControl__mdt(IsRollupLoggingEnabled__c = true));
    String expectedLogMessage = 'hi';
    RollupLogger.Instance.log(expectedLogMessage, System.LoggingLevel.INFO);

    Assert.areEqual(expectedLogMessage, localLogString);
    Assert.areEqual(System.LoggingLevel.INFO, localLogLevel);
  }

  @IsTest
  static void usesRollupControlOverride() {
    RollupControl__mdt differentControl = new RollupControl__mdt(
      IsRollupLoggingEnabled__c = true,
      Id = RollupTestUtils.createId(RollupControl__mdt.SObjectType)
    );
    RollupPlugin__mdt pluginMock = new RollupPlugin__mdt(DeveloperName = 'OrgDefaultControl', RollupControl__c = differentControl.Id);
    RollupPlugin.pluginMocks.add(pluginMock);
    RollupPlugin.pluginMocks.add(new RollupPlugin__mdt(DeveloperName = ExampleLogger.class.getName()));
    RollupRepository.stubControl = differentControl;

    RollupLogger.Instance.log('Should be logged', System.LoggingLevel.DEBUG);

    Assert.areEqual('Should be logged', localLogString);
  }

  private static void setup() {
    Rollup.defaultControl = new RollupControl__mdt(IsRollupLoggingEnabled__c = true);
    RollupPlugin.pluginMocks = new List<RollupPlugin__mdt>{ new RollupPlugin__mdt(DeveloperName = ExampleLogger.class.getName()) };
  }

  // Type.forName requires public visibility
  public class ExampleLogger implements RollupLogger.ILogger {
    public void log(String logString, System.LoggingLevel logLevel) {
      locallogString = logString;
      localLogLevel = logLevel;
    }
    public void log(String logString, Object logObject, System.LoggingLevel logLevel) {
      locallogString = logString;
      localLogObject = logObject;
      localLogLevel = logLevel;
    }
    public void save() {
      wasSaved = true;
    }
    public ExampleLogger updateRollupControl(RollupControl__mdt control) {
      return this;
    }
    public ExampleLogger setExistingStack() {
      return this;
    }
  }

  public class ControlUpdatingLogger extends RollupLogger {
    public override void log(String logString, Object logObject, System.LoggingLevel logLevel) {
      locallogString = logString;
      localLogLevel = logLevel;
    }
  }
}

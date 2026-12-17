@IsTest
private class RollupFlowBulkProcessorTests {
  @TestSetup
  static void setup() {
    upsert as system new RollupSettings__c(IsEnabled__c = true);
    Account acc = new Account(Name = RollupFlowBulkProcessorTests.class.getName());
    insert as system acc;
  }

  @IsTest
  static void shouldNotProcessIfNoRecords() {
    List<Rollup.FlowOutput> outputs = RollupFlowBulkProcessor.addRollup(new List<RollupFlowBulkProcessor.FlowInput>{ new RollupFlowBulkProcessor.FlowInput() });

    System.assertEquals('No records', outputs[0].message);
  }

  @IsTest
  static void returnsOutputWhenNoMetadataMatches() {
    Rollup.onlyUseMockMetadata = true;
    RollupFlowBulkProcessor.FlowInput input = new RollupFlowBulkProcessor.FlowInput();
    input.recordsToRollup = new List<SObject>{ new Contact() };
    input.rollupContext = 'INSERT';

    List<Rollup.FlowOutput> outputs = RollupFlowBulkProcessor.addRollup(new List<RollupFlowBulkProcessor.FlowInput>{ input });

    System.assertEquals(1, outputs.size(), 'Flow requires one output per input');
    System.assertEquals('No matching rollup metadata', outputs[0].message);
  }

  @IsTest
  static void skipsAddingRollupForNoOps() {
    RollupFlowBulkProcessor.FlowInput input = new RollupFlowBulkProcessor.FlowInput();
    // this contact should be filtered out due to not having an AccountId filled out
    input.recordsToRollup = new List<SObject>{ new Contact() };
    input.rollupContext = 'INSERT';

    Rollup.rollupMetadata = new List<Rollup__mdt>{
      new Rollup__mdt(
        RollupOperation__c = 'CONCAT',
        CalcItem__c = 'Contact',
        LookupObject__c = 'Account',
        RollupFieldOnCalcItem__c = 'FirstName',
        LookupFieldOnCalcItem__c = 'AccountId',
        LookupFieldOnLookupObject__c = 'Id',
        RollupFieldOnLookupObject__c = 'Name'
      )
    };

    RollupFlowBulkProcessor.addRollup(new List<RollupFlowBulkProcessor.FlowInput>{ input });

    System.assertEquals(true, Rollup.CACHED_ROLLUPS.isEmpty());
  }

  @IsTest
  static void shouldAddToRollupsIfCMDTPresent() {
    RollupFlowBulkProcessor.FlowInput input = new RollupFlowBulkProcessor.FlowInput();
    input.recordsToRollup = new List<SObject>{ new Contact(AccountId = RollupTestUtils.createId(Account.SObjectType)) };
    input.rollupContext = 'INSERT';

    Rollup.rollupMetadata = new List<Rollup__mdt>{
      new Rollup__mdt(
        RollupOperation__c = 'CONCAT',
        CalcItem__c = 'Contact',
        LookupObject__c = 'Account',
        RollupFieldOnCalcItem__c = 'FirstName',
        LookupFieldOnCalcItem__c = 'AccountId',
        LookupFieldOnLookupObject__c = 'Id',
        RollupFieldOnLookupObject__c = 'Name'
      )
    };

    List<Rollup.FlowOutput> outputs = RollupFlowBulkProcessor.addRollup(new List<RollupFlowBulkProcessor.FlowInput>{ input });

    System.assertNotEquals(true, outputs.isEmpty(), 'Should have passed back data from inputs');
    for (Rollup.FlowOutput output : outputs) {
      System.assertEquals(true, outputs[0].isSuccess, 'Should not error when adding deferred flow rollup');
    }
    System.assertNotEquals(true, Rollup.CACHED_ROLLUPS.isEmpty(), 'Deferred rollup should be kept in buffer');
  }

  @IsTest
  static void shouldAddToRollupsForIntermediateGrandparentReparenting() {
    Account oldGrandparent = [SELECT Id FROM Account WITH SYSTEM_MODE];
    Rollup.onlyUseMockMetadata = true;
    Rollup.rollupMetadata = new List<Rollup__mdt>{
      new Rollup__mdt(
        RollupOperation__c = 'CONCAT',
        CalcItem__c = 'ContactPointAddress',
        LookupObject__c = 'Account',
        RollupFieldOnCalcItem__c = 'Name',
        LookupFieldOnCalcItem__c = 'ContactPointPhoneId',
        LookupFieldOnLookupObject__c = 'Id',
        RollupFieldOnLookupObject__c = 'Name',
        // TODO support polymorphic parent fields here with the correct Type supplied in the calc item where clause
        GrandparentRelationshipFieldPath__c = 'ContactPointPhone.Parent.Name'
      )
    };
    Account newGrandparent = new Account(Name = 'New Grandparent');
    ContactPointPhone parent = new ContactPointPhone(TelephoneNumber = 'Parent', ParentId = oldGrandparent.Id);
    insert as system new List<SObject>{ parent, newGrandparent };
    ContactPointAddress grandchild = new ContactPointAddress(Name = 'Hello', ContactPointPhoneId = parent.Id);
    insert as system grandchild;
    ContactPointPhone updatedParent = parent.clone(true);
    updatedParent.ParentId = newGrandparent.Id;
    update as system updatedParent;

    RollupFlowBulkProcessor.FlowInput input = new RollupFlowBulkProcessor.FlowInput();
    input.recordsToRollup = new List<SObject>{ updatedParent };
    input.oldRecordsToRollup = new List<SObject>{ parent };
    input.rollupContext = 'UPDATE';

    Test.startTest();
    RollupFlowBulkProcessor.addRollup(new List<RollupFlowBulkProcessor.FlowInput>{ input });
    Test.stopTest();

    System.assertEquals(1, Rollup.CACHED_ROLLUPS.size());
  }

  @IsTest
  static void shouldClearOldParentForIntermediateReparenting() {
    Account oldGrandparent = [SELECT Id, Name FROM Account WITH SYSTEM_MODE];
    oldGrandparent.Site = oldGrandparent.Name;
    update as system oldGrandparent;
    Rollup.onlyUseMockMetadata = true;
    Rollup.rollupMetadata = new List<Rollup__mdt>{
      new Rollup__mdt(
        RollupOperation__c = 'CONCAT',
        CalcItem__c = 'ContactPointAddress',
        LookupObject__c = 'Account',
        RollupFieldOnCalcItem__c = 'Name',
        LookupFieldOnCalcItem__c = 'ContactPointPhoneId',
        LookupFieldOnLookupObject__c = 'Id',
        RollupFieldOnLookupObject__c = 'Site',
        GrandparentRelationshipFieldPath__c = 'ContactPointPhone.Parent.Name'
      )
    };
    Account newGrandparent = new Account(Name = 'New Grandparent Again');
    newGrandparent.Site = newGrandparent.Name;
    ContactPointPhone parent = new ContactPointPhone(TelephoneNumber = 'Parent Again', ParentId = oldGrandparent.Id);
    insert as system new List<SObject>{ parent, newGrandparent };
    ContactPointAddress grandchild = new ContactPointAddress(Name = 'Hello Again', ContactPointPhoneId = parent.Id);
    insert as system grandchild;
    ContactPointPhone updatedParent = parent.clone(true);
    updatedParent.ParentId = newGrandparent.Id;
    update as system updatedParent;

    RollupFlowBulkProcessor.FlowInput input = new RollupFlowBulkProcessor.FlowInput();
    input.recordsToRollup = new List<SObject>{ updatedParent };
    input.oldRecordsToRollup = new List<SObject>{ parent };
    input.rollupContext = 'UPDATE';
    input.deferProcessing = false;

    Test.startTest();
    RollupFlowBulkProcessor.addRollup(new List<RollupFlowBulkProcessor.FlowInput>{ input });
    Test.stopTest();

    newGrandparent = [SELECT Site FROM Account WHERE Id = :newGrandparent.Id WITH SYSTEM_MODE];
    System.assertEquals(grandchild.Name, newGrandparent.Site);
    oldGrandparent = [SELECT Site FROM Account WHERE Id = :oldGrandparent.Id WITH SYSTEM_MODE];
    System.assertEquals(null, oldGrandparent.Site, 'Old grandparent value should have been cleared');
  }

  @IsTest
  static void shouldClearGrandparentForIntermediateParentDeletion() {
    Account oldGrandparent = [SELECT Id, Name FROM Account WITH SYSTEM_MODE];
    oldGrandparent.Site = oldGrandparent.Name;
    update as system oldGrandparent;
    Rollup.onlyUseMockMetadata = true;
    Rollup.rollupMetadata = new List<Rollup__mdt>{
      new Rollup__mdt(
        RollupOperation__c = 'CONCAT',
        CalcItem__c = 'ContactPointAddress',
        LookupObject__c = 'Account',
        RollupFieldOnCalcItem__c = 'Name',
        LookupFieldOnCalcItem__c = 'ContactPointPhoneId',
        LookupFieldOnLookupObject__c = 'Id',
        RollupFieldOnLookupObject__c = 'Site',
        GrandparentRelationshipFieldPath__c = 'ContactPointPhone.Parent.Name'
      )
    };
    ContactPointPhone parent = new ContactPointPhone(TelephoneNumber = 'Parent Again', ParentId = oldGrandparent.Id);
    insert as system parent;
    ContactPointAddress grandchild = new ContactPointAddress(Name = 'Hello Again', ContactPointPhoneId = parent.Id);
    insert as system grandchild;

    delete as system parent;

    RollupFlowBulkProcessor.FlowInput input = new RollupFlowBulkProcessor.FlowInput();
    input.recordsToRollup = new List<SObject>{ parent };
    input.rollupContext = 'DELETE';
    input.deferProcessing = false;

    Test.startTest();
    RollupFlowBulkProcessor.addRollup(new List<RollupFlowBulkProcessor.FlowInput>{ input });
    Test.stopTest();

    oldGrandparent = [SELECT Site FROM Account WHERE Id = :oldGrandparent.Id WITH SYSTEM_MODE];
    System.assertEquals(null, oldGrandparent.Site, 'Old grandparent value should have been cleared');
  }

  @IsTest
  static void shouldProcessDeferredFlowRollups() {
    Account acc = [SELECT Id FROM Account WITH SYSTEM_MODE];

    Rollup.defaultControl = new RollupControl__mdt(IsRollupLoggingEnabled__c = true);
    RollupFlowBulkProcessor.FlowInput input = new RollupFlowBulkProcessor.FlowInput();
    input.recordsToRollup = new List<SObject>{ new Opportunity(Amount = 5, AccountId = acc.Id) };
    input.rollupContext = 'INSERT';

    Rollup.rollupMetadata = new List<Rollup__mdt>{
      new Rollup__mdt(
        RollupOperation__c = 'SUM',
        CalcItem__c = 'Opportunity',
        LookupObject__c = 'Account',
        RollupFieldOnCalcItem__c = 'Amount',
        LookupFieldOnCalcItem__c = 'AccountId',
        LookupFieldOnLookupObject__c = 'Id',
        RollupFieldOnLookupObject__c = 'AnnualRevenue'
      )
    };

    RollupFlowBulkProcessor.addRollup(new List<RollupFlowBulkProcessor.FlowInput>{ input });

    Test.startTest();
    RollupFlowBulkSaver.processDeferredRollups();
    Test.stopTest();

    acc = [SELECT AnnualRevenue FROM Account WHERE Id = :acc.Id WITH SYSTEM_MODE];
    System.assertEquals(5, acc.AnnualRevenue);
    System.assertEquals(0, Rollup.CACHED_ROLLUPS.size(), 'Flow rollup buffer should have been flushed!');
  }

  @IsTest
  static void shouldSyncRunFlowWhenToggled() {
    Account acc = [SELECT Id FROM Account WITH SYSTEM_MODE];
    Rollup.defaultControl = new RollupControl__mdt(IsRollupLoggingEnabled__c = true);

    RollupFlowBulkProcessor.FlowInput input = new RollupFlowBulkProcessor.FlowInput();
    input.recordsToRollup = new List<SObject>{ new Opportunity(Amount = 5, AccountId = acc.Id) };
    input.rollupContext = 'INSERT';
    input.shouldRunSync = true;
    input.deferProcessing = false;

    Rollup.rollupMetadata = new List<Rollup__mdt>{
      new Rollup__mdt(
        RollupOperation__c = 'SUM',
        CalcItem__c = 'Opportunity',
        LookupObject__c = 'Account',
        RollupFieldOnCalcItem__c = 'Amount',
        LookupFieldOnCalcItem__c = 'AccountId',
        LookupFieldOnLookupObject__c = 'Id',
        RollupFieldOnLookupObject__c = 'AnnualRevenue'
      )
    };

    // since it should run sync, we don't wrap in start/stopTest
    RollupFlowBulkProcessor.addRollup(new List<RollupFlowBulkProcessor.FlowInput>{ input });

    acc = [SELECT AnnualRevenue FROM Account WHERE Id = :acc.Id WITH SYSTEM_MODE];
    System.assertEquals(5, acc.AnnualRevenue);
  }

  @IsTest
  static void shouldSkipRunWhenContextPartOfListedExclusions() {
    Account acc = [SELECT Id FROM Account WITH SYSTEM_MODE];
    Rollup.defaultControl = new RollupControl__mdt(IsRollupLoggingEnabled__c = true, OnlyRunInFlowContexts__c = 'UPDATE, UPSERT, REFRESH');

    RollupFlowBulkProcessor.FlowInput input = new RollupFlowBulkProcessor.FlowInput();
    input.recordsToRollup = new List<SObject>{ new Opportunity(Amount = 5, AccountId = acc.Id) };
    input.rollupContext = 'INSERT';
    input.shouldRunSync = true;
    input.deferProcessing = false;

    Rollup.rollupMetadata = new List<Rollup__mdt>{
      new Rollup__mdt(
        RollupOperation__c = 'SUM',
        CalcItem__c = 'Opportunity',
        LookupObject__c = 'Account',
        RollupFieldOnCalcItem__c = 'Amount',
        LookupFieldOnCalcItem__c = 'AccountId',
        LookupFieldOnLookupObject__c = 'Id',
        RollupFieldOnLookupObject__c = 'AnnualRevenue'
      )
    };

    // since it should run sync, we don't wrap in start/stopTest
    RollupFlowBulkProcessor.addRollup(new List<RollupFlowBulkProcessor.FlowInput>{ input });

    acc = [SELECT AnnualRevenue FROM Account WHERE Id = :acc.Id WITH SYSTEM_MODE];
    System.assertEquals(null, acc.AnnualRevenue);
  }

  @IsTest
  static void syncUpdatesWithReparentingRunProperly() {
    Account acc = [SELECT Id FROM Account WITH SYSTEM_MODE];
    acc.AnnualRevenue = 5;
    update as system acc;

    RollupFlowBulkProcessor.FlowInput input = new RollupFlowBulkProcessor.FlowInput();
    Opportunity opp = new Opportunity(Amount = acc.AnnualRevenue.intValue(), AccountId = null, Id = RollupTestUtils.createId(Opportunity.SObjectType));
    Opportunity oldOpp = opp.clone(true, true, true);
    oldOpp.AccountId = acc.Id;

    input.recordsToRollup = new List<SObject>{ opp };
    input.oldRecordsToRollup = new List<SObject>{ oldOpp };
    input.rollupContext = 'UPDATE';
    input.shouldRunSync = true;
    input.deferProcessing = false;

    Rollup.rollupMetadata = new List<Rollup__mdt>{
      new Rollup__mdt(
        RollupOperation__c = 'SUM',
        CalcItem__c = 'Opportunity',
        LookupObject__c = 'Account',
        RollupFieldOnCalcItem__c = 'Amount',
        LookupFieldOnCalcItem__c = 'AccountId',
        LookupFieldOnLookupObject__c = 'Id',
        RollupFieldOnLookupObject__c = 'AnnualRevenue'
      )
    };

    // since it should run sync, we don't wrap in start/stopTest
    RollupFlowBulkProcessor.addRollup(new List<RollupFlowBulkProcessor.FlowInput>{ input });

    acc = [SELECT AnnualRevenue FROM Account WHERE Id = :acc.Id WITH SYSTEM_MODE];
    // reparenting should purely subtract from account ...
    System.assertEquals(null, acc.AnnualRevenue);
  }

  @IsTest
  static void shouldPassOrderBysThroughSuccessfully() {
    Account acc = [SELECT Id FROM Account WITH SYSTEM_MODE];
    Rollup.defaultControl = new RollupControl__mdt(IsRollupLoggingEnabled__c = true);

    RollupFlowBulkProcessor.FlowInput input = new RollupFlowBulkProcessor.FlowInput();
    input.recordsToRollup = new List<SObject>{
      new Opportunity(Amount = 7, CloseDate = System.today(), AccountId = acc.Id, Id = RollupTestUtils.createId(Opportunity.SObjectType)),
      new Opportunity(Amount = 3, AccountId = acc.Id, Id = RollupTestUtils.createId(Opportunity.SObjectType)),
      new Opportunity(Amount = 4, CloseDate = System.today().addDays(-1), AccountId = acc.Id, Id = RollupTestUtils.createId(Opportunity.SObjectType))
    };
    input.rollupContext = 'INSERT';
    input.orderByFirstLast = 'CloseDate ascending nulls last';

    Rollup.rollupMetadata = new List<Rollup__mdt>{
      new Rollup__mdt(
        RollupOperation__c = 'FIRST',
        CalcItem__c = 'Opportunity',
        LookupObject__c = 'Account',
        RollupFieldOnCalcItem__c = 'Amount',
        LookupFieldOnCalcItem__c = 'AccountId',
        LookupFieldOnLookupObject__c = 'Id',
        RollupFieldOnLookupObject__c = 'AnnualRevenue'
      )
    };

    Test.startTest();
    RollupFlowBulkProcessor.addRollup(new List<RollupFlowBulkProcessor.FlowInput>{ input });
    RollupFlowBulkSaver.processDeferredRollups();
    Test.stopTest();

    acc = [SELECT AnnualRevenue FROM Account WHERE Id = :acc.Id WITH SYSTEM_MODE];
    System.assertEquals(4, acc.AnnualRevenue);
  }

  @IsTest
  static void shouldNotReportSuccessForInnerFailure() {
    RollupFlowBulkProcessor.FlowInput input = new RollupFlowBulkProcessor.FlowInput();
    input.recordsToRollup = new List<SObject>{ new Opportunity(Amount = 5) };
    input.rollupContext = 'INSERT';

    Rollup.rollupMetadata = new List<Rollup__mdt>{
      new Rollup__mdt(
        RollupOperation__c = 'SUM',
        CalcItem__c = 'Opportunity',
        LookupObject__c = 'Account',
        RollupFieldOnCalcItem__c = 'Kaffufle', // this obviously doesn't exist
        LookupFieldOnCalcItem__c = 'AccountId',
        LookupFieldOnLookupObject__c = 'Id',
        RollupFieldOnLookupObject__c = 'AnnualRevenue'
      )
    };

    Exception ex;
    try {
      RollupFlowBulkProcessor.addRollup(new List<RollupFlowBulkProcessor.FlowInput>{ input });
    } catch (Exception e) {
      ex = e;
    }

    System.assertEquals(true, ex.getMessage().contains('Invalid field Kaffufle for Opportunity'), ex.getMessage() + '\n' + ex.getStackTraceString());
  }

  @IsTest
  static void shouldMapBulkFlowInputToRegularOne() {
    Rollup.rollupMetadata = new List<Rollup__mdt>{
      new Rollup__mdt(
        CalcItem__c = 'Opportunity',
        LookupFieldOnLookupObject__c = 'Id',
        LookupObject__c = 'User',
        RollupOperation__c = 'CONCAT',
        RollupFieldOnLookupObject__c = 'AboutMe'
      )
    };
    Rollup.onlyUseMockMetadata = true;
    RollupFlowBulkProcessor.FlowInput input = new RollupFlowBulkProcessor.FlowInput();
    input.recordsToRollup = new List<SObject>{ new Opportunity(Amount = 5, Id = RollupTestUtils.createId(Opportunity.SObjectType)) };
    input.rollupContext = 'INSERT';
    input.calcItemChangedFields = 'Amount';
    input.calcItemTypeWhenRollupStartedFromParent = 'Opportunity';
    input.calcItemWhereClause = 'Amount = 5';
    input.concatDelimiter = ';';
    input.deferProcessing = true;
    input.fullRecalculationDefaultNumberValue = 0;
    input.grandparentRelationshipFieldPath = 'Account.Owner.Name';
    input.isFullRecordSet = true;
    input.isRollupStartedFromParent = true;
    input.rollupToUltimateParent = true;
    input.ultimateParentLookup = 'AccountId';

    List<Rollup.FlowOutput> outputs = RollupFlowBulkProcessor.addRollup(new List<RollupFlowBulkProcessor.FlowInput>{ input });

    System.assertEquals(1, outputs.size());
    System.assertEquals(true, outputs[0].isSuccess);
  }

  @IsTest
  static void correctlyInvokesGrandparentRollup() {
    Rollup.rollupMetadata = new List<Rollup__mdt>{
      new Rollup__mdt(
        RollupOperation__c = 'CONCAT',
        CalcItem__c = 'Opportunity',
        LookupObject__c = 'User',
        RollupFieldOnCalcItem__c = 'Name',
        LookupFieldOnCalcItem__c = 'AccountId',
        LookupFieldOnLookupObject__c = 'Id',
        RollupFieldOnLookupObject__c = 'AboutMe',
        GrandparentRelationshipFieldPath__c = 'Account.Owner.AboutMe'
      )
    };
    Account acc = [SELECT Id, OwnerId FROM Account WITH SYSTEM_MODE];
    RollupFlowBulkProcessor.FlowInput input = new RollupFlowBulkProcessor.FlowInput();
    input.recordsToRollup = new List<SObject>{ new Opportunity(Name = 'Hi', AccountId = acc.Id, Id = RollupTestUtils.createId(Opportunity.SObjectType)) };
    input.rollupContext = 'INSERT';
    input.deferProcessing = false;

    Test.startTest();
    RollupFlowBulkProcessor.addRollup(new List<RollupFlowBulkProcessor.FlowInput>{ input });
    Test.stopTest();

    User updatedUser = [SELECT AboutMe FROM User WHERE Id = :acc.OwnerId WITH SYSTEM_MODE];
    Assert.areEqual('Hi', updatedUser.AboutMe);
  }

  @IsTest
  static void shouldNotThrowValidationErrorForHierarchyRollups() {
    RollupFlowBulkProcessor.FlowInput input = new RollupFlowBulkProcessor.FlowInput();
    input.recordsToRollup = new List<SObject>{ new Opportunity(Amount = 5) };
    input.rollupContext = 'REFRESH';

    Rollup.rollupMetadata = new List<Rollup__mdt>{
      new Rollup__mdt(
        RollupOperation__c = 'SUM',
        CalcItem__c = 'Opportunity',
        LookupObject__c = 'Account',
        RollupFieldOnCalcItem__c = 'Amount',
        LookupFieldOnCalcItem__c = 'AccountId',
        LookupFieldOnLookupObject__c = 'Id',
        RollupFieldOnLookupObject__c = 'AnnualRevenue',
        UltimateParentLookup__c = 'ParentId',
        RollupToUltimateParent__c = true
      )
    };

    List<Rollup.FlowOutput> outputs = RollupFlowBulkProcessor.addRollup(new List<RollupFlowBulkProcessor.FlowInput>{ input });

    System.assertEquals(1, outputs.size());
    System.assertEquals(true, outputs[0].isSuccess, outputs);
  }

  @IsTest
  static void shouldNotThrowValidationErrorsForUpdatesWithMultipleCmdtRecords() {
    Account acc = [SELECT Id FROM Account WITH SYSTEM_MODE];

    RollupFlowBulkProcessor.FlowInput input = new RollupFlowBulkProcessor.FlowInput();
    input.recordsToRollup = new List<SObject>{
      new Opportunity(Amount = 5, Id = RollupTestUtils.createId(Opportunity.SObjectType), AccountId = acc.Id),
      new Opportunity(Amount = 5, Id = RollupTestUtils.createId(Opportunity.SObjectType), AccountId = acc.Id)
    };
    input.rollupContext = 'UPSERT';
    input.oldRecordsToRollup = new List<SObject>{ null, null };
    input.deferProcessing = false;

    Rollup.rollupMetadata = new List<Rollup__mdt>{
      new Rollup__mdt(
        RollupOperation__c = 'SUM',
        CalcItem__c = 'Opportunity',
        LookupObject__c = 'Account',
        RollupFieldOnCalcItem__c = 'Amount',
        LookupFieldOnCalcItem__c = 'AccountId',
        LookupFieldOnLookupObject__c = 'Id',
        RollupFieldOnLookupObject__c = 'AnnualRevenue'
      ),
      new Rollup__mdt(
        RollupOperation__c = 'COUNT',
        CalcItem__c = 'Opportunity',
        LookupObject__c = 'Account',
        RollupFieldOnCalcItem__c = 'Id',
        LookupFieldOnCalcItem__c = 'AccountId',
        LookupFieldOnLookupObject__c = 'Id',
        RollupFieldOnLookupObject__c = 'NumberOfEmployees'
      )
    };

    Test.startTest();
    List<Rollup.FlowOutput> flowOutputs = RollupFlowBulkProcessor.addRollup(new List<RollupFlowBulkProcessor.FlowInput>{ input });
    Test.stopTest();

    acc = [SELECT AnnualRevenue, NumberOfEmployees FROM Account WITH SYSTEM_MODE];
    System.assertEquals(10, acc.AnnualRevenue, 'Account annual revenue should have summed properly');
    System.assertEquals(2, acc.NumberOfEmployees, 'Account number of employees should have counted properly');
    System.assertEquals(1, flowOutputs.size(), 'Output size should be the same as input size');
  }

  @IsTest
  static void handlesRollupsStartedFromParent() {
    // prior to the introduction of RollupAsyncProcessor.hashedRollups
    // this test was throwing a silent error that has now been fixed
    Rollup.onlyUseMockMetadata = true;
    List<Account> accs = [SELECT Id, AnnualRevenue FROM Account WITH SYSTEM_MODE];
    insert as system new List<SObject>{
      new Opportunity(Amount = 5, AccountId = accs[0].Id, StageName = 'A', CloseDate = System.today(), Name = 'Amount 1'),
      new Opportunity(Amount = 5, AccountId = accs[0].Id, StageName = 'A', CloseDate = System.today(), Name = 'Amount 2')
    };

    RollupFlowBulkProcessor.FlowInput input = new RollupFlowBulkProcessor.FlowInput();
    input.recordsToRollup = accs;
    input.rollupContext = 'UPSERT';
    input.oldRecordsToRollup = new List<SObject>{ null, null };
    input.deferProcessing = false;

    Rollup.rollupMetadata = new List<Rollup__mdt>{
      new Rollup__mdt(
        RollupOperation__c = 'SUM',
        CalcItem__c = 'Opportunity',
        LookupObject__c = 'Account',
        RollupFieldOnCalcItem__c = 'Amount',
        LookupFieldOnCalcItem__c = 'AccountId',
        LookupFieldOnLookupObject__c = 'Id',
        RollupFieldOnLookupObject__c = 'AnnualRevenue',
        IsRollupStartedFromParent__c = true,
        CalcItemWhereClause__c = 'Amount > 0' // validate where clause only runs for children
      )
    };

    Exception ex;
    Test.startTest();
    try {
      RollupFlowBulkProcessor.addRollup(new List<RollupFlowBulkProcessor.FlowInput>{ input });
    } catch (Exception e) {
      ex = e;
    }
    Test.stopTest();

    System.assertEquals(null, ex, 'Exception should not be thrown when child object info can be inferred from CMDT');
    Account acc = [SELECT AnnualRevenue, NumberOfEmployees FROM Account WITH SYSTEM_MODE];
    System.assertEquals(10, acc.AnnualRevenue, 'Account annual revenue should have summed properly');
  }

  @IsTest
  static void rollupOrderBysAreHandledProperlyForParentRollups() {
    Rollup.onlyUseMockMetadata = true;
    List<Account> accs = [SELECT Id, AnnualRevenue FROM Account WITH SYSTEM_MODE];
    insert as system new List<SObject>{
      new Opportunity(Amount = 5, AccountId = accs[0].Id, StageName = 'A', CloseDate = System.today().addDays(5), Name = 'Amount 1'),
      new Opportunity(Amount = 10, AccountId = accs[0].Id, StageName = 'A', CloseDate = System.today(), Name = 'Amount 2')
    };

    RollupFlowBulkProcessor.FlowInput input = new RollupFlowBulkProcessor.FlowInput();
    input.recordsToRollup = accs;
    input.rollupContext = 'UPSERT';
    input.oldRecordsToRollup = new List<SObject>{ null, null };
    input.deferProcessing = false;

    Rollup.rollupMetadata = new List<Rollup__mdt>{
      Rollup.appendOrderByMetadata(
        new Rollup__mdt(
          RollupOperation__c = 'FIRST',
          CalcItem__c = 'Opportunity',
          LookupObject__c = 'Account',
          RollupFieldOnCalcItem__c = 'Amount',
          LookupFieldOnCalcItem__c = 'AccountId',
          LookupFieldOnLookupObject__c = 'Id',
          RollupFieldOnLookupObject__c = 'AnnualRevenue',
          IsRollupStartedFromParent__c = true
        ),
        new List<RollupOrderBy__mdt>{ new RollupOrderBy__mdt(FieldName__c = 'CloseDate', Ranking__c = 0) }
      )
    };

    Exception ex;
    Test.startTest();
    try {
      RollupFlowBulkProcessor.addRollup(new List<RollupFlowBulkProcessor.FlowInput>{ input });
    } catch (Exception e) {
      ex = e;
    }
    Test.stopTest();

    System.assertEquals(null, ex, 'Exception should not be thrown when child object info can be inferred from CMDT');
    Account acc = [SELECT AnnualRevenue, NumberOfEmployees FROM Account WITH SYSTEM_MODE];
    System.assertEquals(10, acc.AnnualRevenue, 'Account annual revenue should have ordered properly');
  }

  @IsTest
  static void supportsOneToManyUpdates() {
    Rollup.rollupMetadata = new List<Rollup__mdt>{
      new Rollup__mdt(
        CalcItem__c = 'Account',
        LookupObject__c = 'Individual',
        LookupFieldOnCalcItem__c = 'Id',
        RollupOperation__c = 'MIN',
        RollupFieldOnLookupObject__c = 'ConsumerCreditScore',
        RollupFieldOnCalcItem__c = 'AnnualRevenue',
        LookupFieldOnLookupObject__c = 'Id',
        GrandparentRelationshipFieldPath__c = 'Contacts.Individual.ConsumerCreditScore',
        OneToManyGrandparentFields__c = 'Contact.AccountId'
      )
    };
    Rollup.onlyUseMockMetadata = true;
    Account acc = (Account) RollupTestUtils.queryRecord(Account.SObjectType, new List<Schema.SObjectField>{ Account.AnnualRevenue, Account.MasterRecordId });
    acc.AnnualRevenue = 67;
    update as system acc;
    Account secondChild = new Account(Name = 'new actual min', AnnualRevenue = 43);
    Individual indy = new Individual(LastName = 'Indy');

    insert as system new List<SObject>{ secondChild, indy };
    insert as system new List<Contact>{
      new Contact(LastName = 'One To Many Child', AccountId = acc.Id, IndividualId = indy.Id),
      new Contact(LastName = 'Second one to many', AccountId = secondChild.Id, IndividualId = indy.Id)
    };

    RollupFlowBulkProcessor.FlowInput input = new RollupFlowBulkProcessor.FlowInput();
    input.recordsToRollup = new List<SObject>{ acc };
    input.rollupContext = 'UPSERT';
    input.oldRecordsToRollup = new List<SObject>{ new Account(Id = acc.Id, AnnualRevenue = secondChild.AnnualRevenue - 1) };
    input.deferProcessing = false;

    Test.startTest();
    RollupFlowBulkProcessor.addRollup(new List<RollupFlowBulkProcessor.FlowInput>{ input });
    Test.stopTest();

    Individual updatedIndy = [SELECT Id, ConsumerCreditScore FROM Individual WHERE Id = :indy.Id WITH SYSTEM_MODE];
    System.assertEquals(secondChild.AnnualRevenue, updatedIndy.ConsumerCreditScore);
  }

  @IsTest
  static void doesNotNoOpForSomeAllNoneRollups() {
    Rollup.rollupMetadata = new List<Rollup__mdt>{
      new Rollup__mdt(
        RollupFieldOnCalcItem__c = 'Id',
        LookupObject__c = 'Account',
        LookupFieldOnCalcItem__c = 'AccountId',
        LookupFieldOnLookupObject__c = 'Id',
        RollupFieldOnLookupObject__c = 'AnnualRevenue',
        RollupOperation__c = 'SOME',
        CalcItem__c = 'Contact',
        CalcItemWhereClause__c = 'FirstName != \'One\''
      ),
      new Rollup__mdt(
        RollupFieldOnCalcItem__c = 'Id',
        LookupObject__c = 'Account',
        LookupFieldOnCalcItem__c = 'AccountId',
        LookupFieldOnLookupObject__c = 'Id',
        RollupFieldOnLookupObject__c = 'Description',
        RollupOperation__c = 'ALL',
        CalcItem__c = 'Contact',
        CalcItemWhereClause__c = 'FirstName != \'One\''
      ),
      new Rollup__mdt(
        RollupFieldOnCalcItem__c = 'Id',
        LookupObject__c = 'Account',
        LookupFieldOnCalcItem__c = 'AccountId',
        LookupFieldOnLookupObject__c = 'Id',
        RollupFieldOnLookupObject__c = 'NumberOfEmployees',
        RollupOperation__c = 'NONE',
        CalcItem__c = 'Contact',
        CalcItemWhereClause__c = 'FirstName != \'One\''
      )
    };
    Rollup.onlyUseMockMetadata = true;
    Account acc = (Account) RollupTestUtils.queryRecord(Account.SObjectType, new List<Schema.SObjectField>());
    acc.Description = 'true';
    acc.AnnualRevenue = 1;
    acc.NumberOfEmployees = 0;
    RollupAsyncProcessor.stubParentRecords = new List<SObject>{ acc };

    Rollup.records = new List<Contact>{ new Contact(FirstName = 'One', AccountId = acc.Id) };

    RollupFlowBulkProcessor.FlowInput input = new RollupFlowBulkProcessor.FlowInput();
    input.recordsToRollup = new List<Contact>{ new Contact(FirstName = 'One', AccountId = acc.Id, Id = RollupTestUtils.createId(Contact.SObjectType)) };
    input.oldRecordsToRollup = new List<SObject>{ new Contact(Id = input.recordsToRollup[0].Id, FirstName = 'One', AccountId = acc.Id) };
    input.rollupContext = 'UPDATE';
    input.deferProcessing = false;

    Test.startTest();
    RollupFlowBulkProcessor.addRollup(new List<RollupFlowBulkProcessor.FlowInput>{ input });
    Test.stopTest();

    Assert.areEqual('false', acc.Description);
    Assert.areEqual(0, acc.AnnualRevenue);
    Assert.areEqual(1, acc.NumberOfEmployees);
  }

  @IsTest
  static void worksWithMixOfParentAndChildRollups() {
    Account acc = [SELECT Id FROM Account WITH SYSTEM_MODE];
    Account secondAccount = new Account(Name = 'Second');
    insert as system secondAccount;
    Opportunity opp = new Opportunity(AccountId = acc.Id, Amount = 1, CloseDate = System.today(), Name = 'Test Opportunity', StageName = 'a');
    insert as system opp;
    insert as system new List<Task>{ new Task(WhatId = opp.Id, Subject = 'Test Task') };

    Rollup.onlyUseMockMetadata = true;
    Rollup.rollupMetadata = new List<Rollup__mdt>{
      new Rollup__mdt(
        CalcItem__c = 'ContactPointAddress',
        RollupFieldOnCalcItem__c = 'PreferenceRank',
        LookupFieldOnCalcItem__c = 'ParentId',
        LookupObject__c = 'Account',
        LookupFieldOnLookupObject__c = 'Id',
        RollupFieldOnLookupObject__c = 'AnnualRevenue',
        RollupOperation__c = 'SUM'
      ),
      new Rollup__mdt(
        ChangedFieldsOnCalcItem__c = 'Subject',
        CalcItem__c = 'Task',
        RollupFieldOnCalcItem__c = 'Id',
        LookupFieldOnCalcItem__c = 'WhatId',
        LookupObject__c = 'Opportunity',
        LookupFieldOnLookupObject__c = 'Id',
        RollupFieldOnLookupObject__c = 'Amount',
        RollupOperation__c = 'COUNT',
        IsRollupStartedFromParent__c = true
      )
    };

    List<ContactPointAddress> cpas = new List<ContactPointAddress>{
      new ContactPointAddress(ParentId = acc.Id, PreferenceRank = 1, Id = RollupTestUtils.createId(ContactPointAddress.SObjectType))
    };

    Test.startTest();
    Rollup.apexContext = TriggerOperation.AFTER_UPDATE;
    Rollup.shouldRun = true;
    RollupFlowBulkProcessor.FlowInput input = new RollupFlowBulkProcessor.FlowInput();
    input.recordsToRollup = cpas;
    input.rollupContext = 'UPSERT';
    input.oldRecordsToRollup = new List<ContactPointAddress>{ new ContactPointAddress(ParentId = secondAccount.Id, PreferenceRank = 0, Id = cpas[0].Id) };
    input.deferProcessing = false;
    RollupFlowBulkProcessor.addRollup(new List<RollupFlowBulkProcessor.FlowInput>{ input });
    Test.stopTest();

    acc = [SELECT AnnualRevenue FROM Account WHERE Id = :acc.Id WITH SYSTEM_MODE];
    Assert.areEqual(1, acc.AnnualRevenue);
  }

  @IsTest
  static void shouldResetGrandparentOnLastFullRecordSetDelete() {
    String parentFilter = '';

    rollupDelete(parentFilter);

    Assert.areEqual(0, [SELECT COUNT() FROM RollupChild__c WITH SYSTEM_MODE]);
    Assert.areEqual(0, [SELECT AmountFromChildren__c FROM RollupGrandparent__c WITH SYSTEM_MODE].AmountFromChildren__c);
  }

  @IsTest
  static void shouldResetGrandparentOnFilteredFullRecordSetDelete() {
    String parentFilter = ' AND RollupParent__r.TextField__c = \'Active\'';

    rollupDelete(parentFilter);

    Assert.areEqual(0, [SELECT COUNT() FROM RollupChild__c WITH SYSTEM_MODE]);
    Assert.areEqual(0, [SELECT AmountFromChildren__c FROM RollupGrandparent__c WITH SYSTEM_MODE].AmountFromChildren__c);
  }

  private static void rollupDelete(String parentFilter) {
    RollupChild__c child = createChild();
    configureMetadata(parentFilter);
    RollupFlowBulkProcessor.FlowInput input = createInput(child);

    Test.startTest();
    verifyRollupStarted(RollupFlowBulkProcessor.addRollup(new List<RollupFlowBulkProcessor.FlowInput>{ input }));
    // Only the explicit Flow action should process this delete, not the test object's trigger.
    RollupSettings__c settings = RollupSettings__c.getInstance();
    settings.IsEnabled__c = false;
    upsert as system settings;
    delete as system child;
    settings.IsEnabled__c = true;
    upsert as system settings;
    Test.stopTest();
  }

  private static final Decimal OLD_AMOUNT = 24318;

  private static RollupChild__c createChild() {
    Rollup.onlyUseMockMetadata = true;
    Rollup.defaultControl = new RollupControl__mdt(ReplaceCalcItemsAsyncWhenOverCount__c = 1);
    RollupSettings__c settings = RollupSettings__c.getInstance();
    settings.IsEnabled__c = true;
    upsert as system settings;
    RollupGrandparent__c grandparent = new RollupGrandparent__c(AmountFromChildren__c = OLD_AMOUNT);
    insert as system grandparent;
    RollupParent__c parent = new RollupParent__c(RollupGrandparent__c = grandparent.Id, NumberField__c = OLD_AMOUNT, TextField__c = 'Active');
    insert as system parent;
    RollupChild__c child = new RollupChild__c(RollupParent__c = parent.Id, NumberField__c = OLD_AMOUNT, TextField__c = 'Active');
    insert as system child;
    Assert.areEqual(OLD_AMOUNT, [SELECT AmountFromChildren__c FROM RollupGrandparent__c WITH SYSTEM_MODE].AmountFromChildren__c);
    return child;
  }

  private static void configureMetadata(String parentFilter) {
    Rollup.rollupMetadata = new List<Rollup__mdt>{
      new Rollup__mdt(
        DeveloperName = 'Discussion807',
        CalcItem__c = 'RollupChild__c',
        LookupObject__c = 'RollupGrandparent__c',
        LookupFieldOnCalcItem__c = 'RollupParent__c',
        LookupFieldOnLookupObject__c = 'Id',
        RollupFieldOnCalcItem__c = 'NumberField__c',
        RollupFieldOnLookupObject__c = 'AmountFromChildren__c',
        GrandparentRelationshipFieldPath__c = 'RollupParent__r.RollupGrandparent__r.AmountFromChildren__c',
        RollupOperation__c = 'SUM',
        CalcItemWhereClause__c = 'TextField__c = \'Active\'' + parentFilter,
        IsFullRecordSet__c = true,
        FullRecalculationDefaultNumberValue__c = 0
      )
    };
  }

  private static RollupFlowBulkProcessor.FlowInput createInput(RollupChild__c child) {
    RollupFlowBulkProcessor.FlowInput input = new RollupFlowBulkProcessor.FlowInput();
    input.recordsToRollup = new List<SObject>{ child };
    input.rollupContext = 'DELETE';
    input.deferProcessing = false;
    return input;
  }

  private static void verifyRollupStarted(List<Rollup.FlowOutput> outputs) {
    Assert.areEqual(1, outputs.size());
    Assert.isTrue(outputs[0].isSuccess, outputs[0].message);
    Assert.areEqual('SUCCESS', outputs[0].message);
  }
}

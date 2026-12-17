@IsTest
private class RollupFlowExtraTests {
  @IsTest
  static void shouldResetGrandparentOnLastFullRecordSetDelete() {
    String parentFilter = '';

    rollupDelete(parentFilter);

    Assert.areEqual(0, [SELECT COUNT() FROM RollupChild__c WITH SYSTEM_MODE]);
    Assert.areEqual(0, [SELECT AmountFromChildren__c FROM RollupGrandparent__c WITH SYSTEM_MODE].AmountFromChildren__c);
  }

  @IsTest
  static void shouldResetGrandparentOnFilteredFullRecordSetDelete() {
    String parentFilter =
      ' AND ' +
      RollupTestUtils.getRelationshipPath(new List<Schema.SObjectField>{ RollupChild__c.RollupParent__c, RollupParent__c.TextField__c }) +
      ' = \'Active\'';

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

  private static RollupChild__c createChild() {
    Rollup.onlyUseMockMetadata = true;
    Rollup.defaultControl = new RollupControl__mdt(ReplaceCalcItemsAsyncWhenOverCount__c = 1);
    RollupSettings__c settings = RollupSettings__c.getInstance();
    settings.IsEnabled__c = true;
    upsert as system settings;
    Decimal oldAmount = 24318;
    RollupGrandparent__c grandparent = new RollupGrandparent__c(AmountFromChildren__c = oldAmount);
    insert as system grandparent;
    RollupParent__c parent = new RollupParent__c(RollupGrandparent__c = grandparent.Id, NumberField__c = oldAmount, TextField__c = 'Active');
    insert as system parent;
    RollupChild__c child = new RollupChild__c(RollupParent__c = parent.Id, NumberField__c = oldAmount, TextField__c = 'Active');
    insert as system child;
    Assert.areEqual(oldAmount, [SELECT AmountFromChildren__c FROM RollupGrandparent__c WITH SYSTEM_MODE].AmountFromChildren__c);
    return child;
  }

  private static void configureMetadata(String parentFilter) {
    Rollup.rollupMetadata = new List<Rollup__mdt>{
      new Rollup__mdt(
        DeveloperName = 'Discussion807',
        CalcItem__c = RollupChild__c.SObjectType.toString(),
        LookupObject__c = RollupGrandparent__c.SObjectType.toString(),
        LookupFieldOnCalcItem__c = RollupChild__c.RollupParent__c.toString(),
        LookupFieldOnLookupObject__c = RollupGrandparent__c.Id.toString(),
        RollupFieldOnCalcItem__c = RollupChild__c.NumberField__c.toString(),
        RollupFieldOnLookupObject__c = RollupGrandparent__c.AmountFromChildren__c.toString(),
        GrandparentRelationshipFieldPath__c = RollupTestUtils.getRelationshipPath(
          new List<Schema.SObjectField>{ RollupChild__c.RollupParent__c, RollupParent__c.RollupGrandparent__c, RollupGrandparent__c.AmountFromChildren__c }
        ),
        RollupOperation__c = 'SUM',
        CalcItemWhereClause__c = RollupChild__c.TextField__c.toString() + ' = \'Active\'' + parentFilter,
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
